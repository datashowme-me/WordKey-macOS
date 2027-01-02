import Foundation
import SwiftUI
import Observation
#if os(macOS)
import AppKit
#endif

@MainActor
@Observable
final class AppStore {
    var activeSection: AppSection = .practice {
        didSet {
            if oldValue != activeSection { persistState() }
        }
    }

    var settings: AppSettings {
        didSet {
            if oldValue.wordOrder != settings.wordOrder {
                if settings.wordOrder == .shuffle {
                    shuffleSeed &+= 1
                }
                globalIndex = 0
                resetTypingForCurrentWord(autoSpeak: true)
            }
            if oldValue.keySoundProfile != settings.keySoundProfile && settings.keySound {
                SoundManager.shared.preloadKeySoundProfile(settings.keySoundProfile)
            }
            applyAppearance()
            persistState()
        }
    }

    var practiceMode: PracticeMode = .copy {
        didSet {
            guard oldValue != practiceMode else { return }
            settings.dictationMode = practiceMode != .copy
            resetTypingForCurrentWord(autoSpeak: true)
            persistState()
        }
    }

    var words: [WordItem] = OfficialCatalog.starterWords {
        didSet { wordsRevision &+= 1 }
    }
    var deckTitle: String = "Fountype 精选核心词表"
    var activeDictId: String = "starter"
    var loadingDictId: String? = nil
    var globalIndex: Int = 0
    var shuffleSeed: UInt64 = UInt64(Date().timeIntervalSince1970)
    var isNotebookDrill: Bool = false
    var isReviewSession: Bool = false

    // Typing state for current word
    var typedLength: Int = 0
    var hasErrorFlash: Bool = false
    var errorShakeToken: Int = 0
    var mistakesInWord: Int = 0
    var hintCount: Int = 0
    var revealedHintIdx: Int? = nil
    var peekMeaningInDictation: Bool = false
    var lastPressedKey: String? = nil
    var wordStartTime: Date = Date()

    // Persisted collections
    var notebook: [NotebookWordItem] = [] {
        didSet { notebookRevision &+= 1 }
    }
    var reviewEvents: [ReviewEvent] = [] {
        didSet { eventsRevision &+= 1 }
    }
    var checkIns: [String: DailyCheckInRecord] = [:] {
        didSet { checkInsRevision &+= 1 }
    }
    var badges: [BadgeItem] = OfficialCatalog.defaultBadges
    var history: [TaskProgressPoint] = []
    var totalPracticed: Int = 0
    var learnerProfile: LearnerProfile = LearnerProfile()
    var dailyPlanDismissedDate: String = ""

    // Session metrics
    var stats: TypingStats = TypingStats()

    // Modals, non-blocking banners & interactive toast (with Undo support)
    var isWorksheetPresented: Bool = false
    var isBackupPresented: Bool = false
    var isDailyPlanPresented: Bool = false
    var isOnboardingPresented: Bool = false
    var isCommandPalettePresented: Bool = false
    var isSettingsPresented: Bool = false
    var toastMessage: String = ""
    var toastActionTitle: String? = nil
    @ObservationIgnored var toastAction: (() -> Void)? = nil
    @ObservationIgnored weak var undoManager: UndoManager? = nil

    @ObservationIgnored private var lastDeletedEntry: (item: NotebookWordItem, index: Int)? = nil
    @ObservationIgnored private var typingStarted = false
    @ObservationIgnored private var lastKeystrokeTime: TimeInterval = 0
    @ObservationIgnored private var pendingClockSec = 0
    @ObservationIgnored private var clockTimer: Timer?
    @ObservationIgnored private var keyEventMonitor: Any?
    @ObservationIgnored private var toastWorkItem: DispatchWorkItem?
    @ObservationIgnored private var completeWorkItem: DispatchWorkItem?
    @ObservationIgnored private var errorFlashWorkItem: DispatchWorkItem?

    // Performance caches (invalidated deterministically by revision counters)
    @ObservationIgnored private var wordsRevision: UInt64 = 0
    @ObservationIgnored private var notebookRevision: UInt64 = 0
    @ObservationIgnored private var eventsRevision: UInt64 = 0
    @ObservationIgnored private var checkInsRevision: UInt64 = 0

    private struct OrderedWordsCacheKey: Equatable {
        let wordsRev: UInt64
        let order: WordOrderMode
        let seed: UInt64
        let isReview: Bool
    }
    @ObservationIgnored private var cachedOrderedKey: OrderedWordsCacheKey?
    @ObservationIgnored private var cachedOrderedWords: [WordItem] = []

    @ObservationIgnored private var cachedNotebookLookupRev: UInt64 = .max
    @ObservationIgnored private var cachedNotebookWordSet: Set<String> = []
    @ObservationIgnored private var cachedNotebookLemmaSet: Set<String> = []

    @ObservationIgnored private var cachedDueKey: (rev: UInt64, day: String)?
    @ObservationIgnored private var cachedDueWords: [NotebookWordItem] = []

    @ObservationIgnored private var cachedStreakKey: (rev: UInt64, day: String)?
    @ObservationIgnored private var cachedStreakSummary: StreakSummary?

    @ObservationIgnored private var cachedDashboardKey: (nb: UInt64, ev: UInt64, ci: UInt64, day: String)?
    @ObservationIgnored private var cachedDashboard: MasteryDashboard?

    @ObservationIgnored private var cachedDeckProgressKey: (nb: UInt64, ev: UInt64, day: String)?
    @ObservationIgnored private var cachedDeckProgressMap: [String: (practiced: Int, due: Int, percent: Double)] = [:]

    init() {
        let loaded = PersistenceStore.shared.load()
        self.settings = loaded.settings
        self.notebook = loaded.notebook
        self.reviewEvents = loaded.reviewEvents
        self.checkIns = loaded.checkIns
        self.badges = loaded.badges
        self.history = loaded.history
        self.totalPracticed = loaded.totalPracticed
        self.learnerProfile = loaded.learnerProfile
        self.dailyPlanDismissedDate = loaded.dailyPlanDismissedDate
        self.activeSection = loaded.activeSection
        self.practiceMode = loaded.practiceMode
        self.globalIndex = loaded.globalIndex

        applyAppearance()
        DictionaryEngine.shared.warmOfflineIndex()
        if loaded.settings.keySound {
            SoundManager.shared.preloadKeySoundProfile(loaded.settings.keySoundProfile)
        }

        // Restore last chosen official dictionary & saved word position cleanly
        let restoredIndex = loaded.globalIndex
        if loaded.activeDictId != "starter" {
            Task {
                await self.loadDictionary(dictId: loaded.activeDictId, switchToPractice: false, silent: true, preserveIndex: restoredIndex)
            }
        }

        // Non-blocking philosophy (WWDC26 P2-1): no forced modal onboarding wall on launch;
        // only show daily review plan if due words exist and user hasn't dismissed it today.
        let todayKey = RetentionEngine.localDateKey()
        if loaded.settings.hasCompletedOnboarding,
           loaded.dailyPlanDismissedDate != todayKey,
           !RetentionEngine.dueReviewQueue(from: loaded.notebook).isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.isDailyPlanPresented = true
            }
        }

        #if os(macOS)
        installKeyboardMonitor()
        #endif
        FountypeIntentRouter.shared.attach(self)
        SpotlightIndexer.shared.reindexAll(self.notebook)
    }

    deinit {
        clockTimer?.invalidate()
        #if os(macOS)
        if let monitor = keyEventMonitor {
            NSEvent.removeMonitor(monitor)
        }
        #endif
    }

    // MARK: - Reliable Native macOS Keystroke Capture (works even under Chinese IME)

    #if os(macOS)
    private static let ansiKeyCodeMap: [UInt16: Character] = [
        0: "a", 1: "s", 2: "d", 3: "f", 4: "h", 5: "g", 6: "z", 7: "x", 8: "c", 9: "v",
        11: "b", 12: "q", 13: "w", 14: "e", 15: "r", 16: "y", 17: "t",
        18: "1", 19: "2", 20: "3", 21: "4", 22: "6", 23: "5", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0",
        31: "o", 32: "u", 34: "i", 35: "p", 37: "l", 38: "j", 39: "'", 40: "k", 41: ";",
        43: ",", 44: "/", 45: "n", 46: "m", 47: ".", 49: " "
    ]

    private func installKeyboardMonitor() {
        keyEventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }

            // Only intercept keystrokes in the main Fountype window (never in Settings window, MenuBarExtra popover, or attached sheets)
            guard let win = event.window,
                  win.canBecomeMain,
                  win.attachedSheet == nil,
                  win.identifier?.rawValue != "com_apple_SwiftUI_Settings_window" else {
                return event
            }

            // Escape closes Command Palette if open
            if self.isCommandPalettePresented {
                if event.keyCode == 53 {
                    self.isCommandPalettePresented = false
                    return nil
                }
                return event
            }

            guard self.activeSection == .practice, !self.isAnySheetOpen else {
                return event
            }

            let mods = event.modifierFlags.intersection([.command, .control, .option])
            if !mods.isEmpty {
                return event
            }

            // Allow Shift+Tab to pass through for full keyboard navigation accessibility
            if event.keyCode == 48 && event.modifierFlags.contains(.shift) {
                return event
            }

            // Yield if user is actively typing inside a TextField / TextEditor
            if let responder = win.firstResponder, responder is NSTextView {
                return event
            }

            switch event.keyCode {
            case 48: // Tab -> Replay pronunciation
                self.playCurrentWordAudio()
                return nil
            case 53: // Escape -> Reset current word
                self.handleResetCurrentWord()
                return nil
            case 51: // Delete / Backspace
                self.handleBackspace()
                return nil
            case 49: // Space
                self.handleCharacterInput(" ")
                return nil
            default:
                break
            }

            let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " '-.,/"))
            if let raw = event.charactersIgnoringModifiers, raw.count == 1, let ch = raw.first,
               let scalar = ch.unicodeScalars.first, scalar.isASCII, allowed.contains(scalar) {
                self.handleCharacterInput(ch)
                return nil
            }
            if let mapped = Self.ansiKeyCodeMap[event.keyCode] {
                self.handleCharacterInput(mapped)
                return nil
            }
            return event
        }
    }
    #endif

    // MARK: - Computed Properties

    var isAnySheetOpen: Bool {
        isWorksheetPresented || isBackupPresented || isDailyPlanPresented || isOnboardingPresented || isCommandPalettePresented || isSettingsPresented
    }

    var preferredColorScheme: ColorScheme? {
        switch settings.theme {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var shouldShowProfileBanner: Bool {
        !settings.hasCompletedOnboarding
    }

    var isGuidedProfile: Bool {
        settings.workspaceProfile == .guided
    }

    /// Guided (student) mode blocks external 3rd-party AI calls unless explicitly unlocked by a parent (WWDC26 P1-5).
    var isExternalBYOKAllowed: Bool {
        let configured = settings.byokAi.enabled && !settings.byokAi.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard configured else { return false }
        return !isGuidedProfile || settings.allowExternalAIInGuidedMode
    }

    var canUseAIEnrichment: Bool {
        let onDeviceReady = settings.useOnDeviceAI && OnDeviceIntelligence.shared.currentStatus().isAvailable
        return onDeviceReady || isExternalBYOKAllowed
    }

    func selectWorkspaceProfile(_ profile: WorkspaceProfile, finishOnboarding: Bool = false) {
        settings.workspaceProfile = profile
        if finishOnboarding {
            settings.hasCompletedOnboarding = true
            isOnboardingPresented = false
        }
        if profile == .guided {
            settings.fingerHints = true
        }
        persistState()
        showToast("已切换至「\(profile.title) · \(profile.subtitle)」")
    }

    func dismissProfileBanner() {
        settings.hasCompletedOnboarding = true
        persistState()
    }

    func cyclePracticeMode() {
        let all = PracticeMode.allCases
        if let idx = all.firstIndex(of: practiceMode) {
            practiceMode = all[(idx + 1) % all.count]
            showToast("练习模式：\(practiceMode.label)")
        }
    }

    func deckProgress(for dictId: String) -> (practiced: Int, due: Int, percent: Double) {
        // Touch observed collections so SwiftUI tracks updates
        _ = notebook.count
        _ = reviewEvents.count

        let todayKey = RetentionEngine.localDateKey()
        if let key = cachedDeckProgressKey,
           key.nb == notebookRevision,
           key.ev == eventsRevision,
           key.day == todayKey {
            return cachedDeckProgressMap[dictId] ?? (0, 0, 0)
        }

        // Single-pass aggregation across all 15 official dictionaries
        let now = Date()
        var nbCountByDict: [String: Int] = [:]
        var dueByDict: [String: Int] = [:]
        var masteredByDict: [String: Int] = [:]
        var eventLemmasByDict: [String: Set<String>] = [:]

        let dicts = OfficialCatalog.dictionaries
        let knownIds = Set(dicts.map(\.id))
        let lowerTitles: [(id: String, lowerTitle: String)] = dicts.map { ($0.id, $0.shortTitle.lowercased()) }

        for item in notebook {
            var matchedId: String? = nil
            if let dash = item.id.firstIndex(of: "-") {
                let prefix = String(item.id[..<dash])
                if knownIds.contains(prefix) {
                    matchedId = prefix
                }
            }
            if matchedId == nil, let srcLower = item.sourceTitle?.lowercased(), !srcLower.isEmpty {
                for entry in lowerTitles where srcLower.contains(entry.lowerTitle) {
                    matchedId = entry.id
                    break
                }
            }
            guard let mid = matchedId else { continue }
            nbCountByDict[mid, default: 0] += 1
            if RetentionEngine.isWordDueToday(item, now: now) {
                dueByDict[mid, default: 0] += 1
            }
            if item.isMastered || item.verifiedMastered {
                masteredByDict[mid, default: 0] += 1
            }
        }

        for ev in reviewEvents {
            if let dash = ev.wordId.firstIndex(of: "-") {
                let prefix = String(ev.wordId[..<dash])
                if knownIds.contains(prefix) {
                    eventLemmasByDict[prefix, default: []].insert(ev.lemma)
                }
            }
        }

        var map: [String: (practiced: Int, due: Int, percent: Double)] = [:]
        map.reserveCapacity(dicts.count)
        for meta in dicts {
            let id = meta.id
            let practiced = max(nbCountByDict[id] ?? 0, eventLemmasByDict[id]?.count ?? 0)
            let due = dueByDict[id] ?? 0
            let mastered = masteredByDict[id] ?? 0
            let denom = max(1, meta.wordCountApprox)
            let ratio = min(1.0, Double(max(mastered, practiced)) / Double(denom))
            map[id] = (practiced, due, ratio)
        }

        cachedDeckProgressMap = map
        cachedDeckProgressKey = (notebookRevision, eventsRevision, todayKey)
        return map[dictId] ?? (0, 0, 0)
    }

    var orderedWords: [WordItem] {
        let currentOrder = settings.wordOrder
        let currentSeed = shuffleSeed
        let reviewFlag = isReviewSession
        let sourceWords = words

        if reviewFlag || sourceWords.count <= 1 || currentOrder == .default {
            return sourceWords
        }

        let key = OrderedWordsCacheKey(
            wordsRev: wordsRevision,
            order: currentOrder,
            seed: currentSeed,
            isReview: reviewFlag
        )
        if cachedOrderedKey == key {
            return cachedOrderedWords
        }

        let computed: [WordItem]
        switch currentOrder {
        case .default:
            computed = sourceWords
        case .az:
            // Schwartzian transform with ASCII/lowercased key avoids O(N log N) ICU collation overhead
            computed = sourceWords
                .map { ($0.word.lowercased(), $0) }
                .sorted { $0.0 < $1.0 }
                .map(\.1)
        case .za:
            computed = sourceWords
                .map { ($0.word.lowercased(), $0) }
                .sorted { $0.0 > $1.0 }
                .map(\.1)
        case .lengthAsc:
            computed = sourceWords
                .map { ($0.word.count, $0.word.lowercased(), $0) }
                .sorted { a, b in
                    if a.0 != b.0 { return a.0 < b.0 }
                    return a.1 < b.1
                }
                .map(\.2)
        case .lengthDesc:
            computed = sourceWords
                .map { ($0.word.count, $0.word.lowercased(), $0) }
                .sorted { a, b in
                    if a.0 != b.0 { return a.0 > b.0 }
                    return a.1 < b.1
                }
                .map(\.2)
        case .shuffle:
            var copy = sourceWords
            var state = currentSeed &* 6364136223846793005 &+ 1442695040888963407
            for i in stride(from: copy.count - 1, through: 1, by: -1) {
                state = state &* 6364136223846793005 &+ 1442695040888963407
                let j = Int(state % UInt64(i + 1))
                copy.swapAt(i, j)
            }
            computed = copy
        }

        cachedOrderedWords = computed
        cachedOrderedKey = key
        return computed
    }

    var taskSize: Int { max(5, min(100, settings.taskSize)) }

    var safeGlobalIndex: Int {
        let list = orderedWords
        guard !list.isEmpty else { return 0 }
        return max(0, min(globalIndex, list.count - 1))
    }

    var totalTasks: Int {
        max(1, Int(ceil(Double(orderedWords.count) / Double(taskSize))))
    }

    var currentTaskIndex: Int {
        safeGlobalIndex / taskSize
    }

    var localWordIndex: Int {
        safeGlobalIndex % taskSize
    }

    var currentTaskWords: [WordItem] {
        let list = orderedWords
        guard !list.isEmpty else { return [] }
        let start = currentTaskIndex * taskSize
        let end = min(start + taskSize, list.count)
        guard start < end else { return [] }
        return Array(list[start..<end])
    }

    var currentWord: WordItem? {
        let list = orderedWords
        guard !list.isEmpty else { return nil }
        return list[safeGlobalIndex]
    }

    var nextExpectedCharacter: Character? {
        guard let w = currentWord else { return nil }
        let chars = Array(w.word)
        guard typedLength < chars.count else { return nil }
        return chars[typedLength]
    }

    var dueWords: [NotebookWordItem] {
        _ = notebook.count
        let day = RetentionEngine.localDateKey()
        if let key = cachedDueKey, key.rev == notebookRevision, key.day == day {
            return cachedDueWords
        }
        let result = RetentionEngine.dueReviewQueue(from: notebook)
        cachedDueWords = result
        cachedDueKey = (notebookRevision, day)
        return result
    }

    var streakSummary: StreakSummary {
        _ = checkIns.count
        let day = RetentionEngine.localDateKey()
        if let key = cachedStreakKey, key.rev == checkInsRevision, key.day == day, let cached = cachedStreakSummary {
            return cached
        }
        let result = RetentionEngine.computeStreakSummary(checkIns: checkIns)
        cachedStreakSummary = result
        cachedStreakKey = (checkInsRevision, day)
        return result
    }

    var masteryDashboard: MasteryDashboard {
        _ = notebook.count
        _ = reviewEvents.count
        _ = checkIns.count
        let day = RetentionEngine.localDateKey()
        if let key = cachedDashboardKey,
           key.nb == notebookRevision,
           key.ev == eventsRevision,
           key.ci == checkInsRevision,
           key.day == day,
           let cached = cachedDashboard {
            return cached
        }
        let result = MasteryEngine.computeDashboard(notebook: notebook, reviewEvents: reviewEvents, checkIns: checkIns)
        cachedDashboard = result
        cachedDashboardKey = (notebookRevision, eventsRevision, checkInsRevision, day)
        return result
    }

    var todayPracticedCount: Int {
        max(streakSummary.todayRecord?.wordsPracticed ?? 0, stats.correctWords)
    }

    func isSavedInNotebook(_ word: WordItem) -> Bool {
        _ = notebook.count
        if cachedNotebookLookupRev != notebookRevision {
            var wordsSet: Set<String> = []
            var lemmasSet: Set<String> = []
            wordsSet.reserveCapacity(notebook.count)
            lemmasSet.reserveCapacity(notebook.count)
            for item in notebook {
                wordsSet.insert(item.word.lowercased())
                let l = item.lemma.lowercased()
                if l.count >= 3 { lemmasSet.insert(l) }
            }
            cachedNotebookWordSet = wordsSet
            cachedNotebookLemmaSet = lemmasSet
            cachedNotebookLookupRev = notebookRevision
        }
        let target = word.word.lowercased()
        if cachedNotebookWordSet.contains(target) { return true }
        let lemma = MasteryEngine.normalizeLemma(target)
        return lemma.count >= 3 && cachedNotebookLemmaSet.contains(lemma)
    }

    // MARK: - Appearance & Persistence

    func applyAppearance() {
        #if os(macOS)
        switch settings.theme {
        case .system:
            NSApp?.appearance = nil
        case .light:
            NSApp?.appearance = NSAppearance(named: .aqua)
        case .dark:
            NSApp?.appearance = NSAppearance(named: .darkAqua)
        }
        #endif
    }

    func toggleTheme() {
        switch settings.theme {
        case .light: settings.theme = .dark
        case .dark: settings.theme = .light
        case .system: settings.theme = .dark
        }
        showToast("已切换至「\(settings.theme.label)」")
    }

    func persistState() {
        let snapshot = PersistedState(
            settings: settings,
            notebook: notebook,
            reviewEvents: Array(reviewEvents.suffix(5000)),
            checkIns: checkIns,
            badges: badges,
            history: Array(history.suffix(60)),
            totalPracticed: totalPracticed,
            learnerProfile: learnerProfile,
            dailyPlanDismissedDate: dailyPlanDismissedDate,
            activeDictId: activeDictId,
            activeSection: activeSection,
            practiceMode: practiceMode,
            globalIndex: safeGlobalIndex
        )
        PersistenceStore.shared.save(snapshot)
    }

    func showToast(_ message: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        toastMessage = message
        toastActionTitle = actionTitle
        toastAction = action
        toastWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.toastMessage = ""
            self?.toastActionTitle = nil
            self?.toastAction = nil
        }
        toastWorkItem = item
        let delay: TimeInterval = actionTitle != nil ? 5.0 : 3.2
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }

    func invokeToastAction() {
        let action = toastAction
        toastMessage = ""
        toastActionTitle = nil
        toastAction = nil
        toastWorkItem?.cancel()
        action?()
    }

    // MARK: - Session Timer (Energy-efficient: runs only while actively typing, auto-pauses on idle)

    private func ensureClockTimerRunning() {
        guard clockTimer == nil else { return }
        let timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let idleSec = Date().timeIntervalSinceReferenceDate - self.lastKeystrokeTime
                guard self.typingStarted,
                      self.activeSection == .practice,
                      !self.isAnySheetOpen,
                      idleSec <= 15.0 else {
                    self.pauseClockTimer()
                    return
                }
                self.stats.elapsedSeconds += 1
                let mins = max(Double(self.stats.elapsedSeconds) / 60.0, 0.05)
                self.stats.wpm = Int(round(Double(self.stats.correctKeystrokes) / 5.0 / mins))
                self.pendingClockSec += 1
                if self.pendingClockSec >= 5 {
                    let flush = self.pendingClockSec
                    self.pendingClockSec = 0
                    self.recordDailyProgress(elapsedSeconds: flush)
                }
            }
        }
        timer.tolerance = 0.25
        clockTimer = timer
    }

    private func pauseClockTimer() {
        clockTimer?.invalidate()
        clockTimer = nil
        if pendingClockSec > 0 {
            let flush = pendingClockSec
            pendingClockSec = 0
            recordDailyProgress(elapsedSeconds: flush)
        }
    }

    // MARK: - Deck & Review Controls

    func loadDictionary(dictId: String, switchToPractice: Bool = true, silent: Bool = false, preserveIndex: Int? = nil) async {
        if dictId == "starter" {
            words = OfficialCatalog.starterWords
            deckTitle = "Fountype 精选核心词表"
            activeDictId = "starter"
            globalIndex = max(0, min(preserveIndex ?? 0, max(0, words.count - 1)))
            isNotebookDrill = false
            isReviewSession = false
            if switchToPractice { activeSection = .practice }
            resetTypingForCurrentWord(autoSpeak: !silent)
            persistState()
            return
        }

        loadingDictId = dictId
        do {
            let result = try await DictionaryEngine.shared.loadOfficialDictionary(dictId: dictId)
            words = result.words
            deckTitle = result.meta.shortTitle
            activeDictId = result.meta.id
            globalIndex = max(0, min(preserveIndex ?? 0, max(0, result.words.count - 1)))
            isNotebookDrill = false
            isReviewSession = false
            loadingDictId = nil
            if switchToPractice { activeSection = .practice }
            resetTypingForCurrentWord(autoSpeak: !silent)
            persistState()
            if !silent {
                showToast("已载入离线词库「\(result.meta.shortTitle)」（\(result.words.count) 词）")
            }
        } catch {
            loadingDictId = nil
            if !silent {
                showToast(error.localizedDescription)
            }
        }
    }

    func loadExtractedWords(_ extracted: [WordItem], title: String, switchToPractice: Bool = true) {
        guard !extracted.isEmpty else {
            showToast("未提取到有效英文单词")
            return
        }
        words = extracted
        deckTitle = title
        activeDictId = "starter"
        globalIndex = 0
        isNotebookDrill = false
        isReviewSession = false
        unlockBadge("web_extract")
        if switchToPractice { activeSection = .practice }
        resetTypingForCurrentWord(autoSpeak: true)
        showToast("已载入「\(title)」（\(extracted.count) 词）")
    }

    func practiceSingleWord(_ word: WordItem) {
        let key = word.word.lowercased()
        if let idx = orderedWords.firstIndex(where: { $0.word.lowercased() == key }) {
            globalIndex = idx
        } else {
            words.insert(word, at: 0)
            globalIndex = 0
        }
        activeSection = .practice
        resetTypingForCurrentWord(autoSpeak: true)
        showToast("已切换至「\(word.word)」即时默写")
    }

    func startEbbinghausReview() {
        let due = dueWords
        if !due.isEmpty {
            words = due.map { $0.toWordItem() }
            deckTitle = "艾宾浩斯今日复习 (\(due.count) 词)"
            globalIndex = 0
            isNotebookDrill = true
            isReviewSession = true
            activeSection = .practice
            resetTypingForCurrentWord(autoSpeak: true)
            showToast("已按艾宾浩斯优先级载入 \(due.count) 个到期复习词")
            return
        }
        let unmastered = notebook.filter { !$0.isMastered }
        if !unmastered.isEmpty {
            words = unmastered.map { $0.toWordItem() }
            deckTitle = "生词提前巩固 (\(unmastered.count) 词)"
            globalIndex = 0
            isNotebookDrill = true
            isReviewSession = true
            activeSection = .practice
            resetTypingForCurrentWord(autoSpeak: true)
            showToast("今日到期复习已清空，已载入 \(unmastered.count) 个未掌握生词")
            return
        }
        if !notebook.isEmpty {
            words = notebook.map { $0.toWordItem() }
            deckTitle = "生词本全量巩固 (\(notebook.count) 词)"
            globalIndex = 0
            isNotebookDrill = true
            isReviewSession = false
            activeSection = .practice
            resetTypingForCurrentWord(autoSpeak: true)
            showToast("已载入全部 \(notebook.count) 个生词综合巩固")
            return
        }
        showToast("生词本当前为空，练习中的错词会自动加入艾宾浩斯计划")
    }

    func startIndependentExam(targetWords: [WordItem], title: String) {
        guard !targetWords.isEmpty else {
            showToast("当前没有可测试的词汇")
            return
        }
        words = targetWords
        deckTitle = title
        globalIndex = 0
        isNotebookDrill = true
        isReviewSession = false
        practiceMode = .exam
        activeSection = .practice
        resetTypingForCurrentWord(autoSpeak: true)
        showToast("已开启「\(title)」（无提示独立测试）")
    }

    func startDelayed7dTest() {
        let queue = masteryDashboard.delayed7dQueue
        guard !queue.isEmpty else {
            showToast("目前暂无满 7 天待延迟验证的词汇")
            return
        }
        startIndependentExam(targetWords: queue, title: "7 天延迟记忆验证 (\(queue.count) 词)")
    }

    func reshuffleDeck() {
        shuffleSeed &+= 1
        settings.wordOrder = .shuffle
        globalIndex = 0
        resetTypingForCurrentWord(autoSpeak: true)
        showToast("已重新随机打乱当前词表")
    }

    func jumpToTask(_ taskIdx: Int) {
        let clamped = max(0, min(taskIdx, totalTasks - 1))
        globalIndex = min(clamped * taskSize, max(0, orderedWords.count - 1))
        resetTypingForCurrentWord(autoSpeak: true)
        persistState()
    }

    func jumpToGlobalIndex(_ idx: Int) {
        globalIndex = max(0, min(idx, max(0, orderedWords.count - 1)))
        resetTypingForCurrentWord(autoSpeak: true)
        persistState()
    }

    func skipCurrentWord() {
        let total = max(1, orderedWords.count)
        globalIndex = (safeGlobalIndex + 1) % total
        resetTypingForCurrentWord(autoSpeak: true)
        persistState()
    }

    // MARK: - Typing Engine

    func resetTypingForCurrentWord(autoSpeak: Bool) {
        completeWorkItem?.cancel()
        completeWorkItem = nil
        errorFlashWorkItem?.cancel()
        errorFlashWorkItem = nil

        typedLength = 0
        hasErrorFlash = false
        mistakesInWord = 0
        hintCount = 0
        revealedHintIdx = nil
        peekMeaningInDictation = false
        wordStartTime = Date()

        if autoSpeak, currentWord != nil, (settings.autoPlayAudio || practiceMode == .dictation), activeSection == .practice, !isAnySheetOpen {
            playCurrentWordAudio()
        }
    }

    func playCurrentWordAudio() {
        guard let w = currentWord else { return }
        SoundManager.shared.speakWord(
            w.word,
            accent: settings.accent,
            rate: settings.audioRate,
            repeatCount: settings.audioRepeat
        )
    }

    func revealSingleLetterHint() {
        guard practiceMode != .exam, let w = currentWord, typedLength < w.word.count else { return }
        hintCount += 1
        revealedHintIdx = typedLength
    }

    func handleBackspace() {
        completeWorkItem?.cancel()
        completeWorkItem = nil
        if settings.keySound {
            SoundManager.shared.playKeyClick(profile: settings.keySoundProfile, isBigKey: true)
        }
        typedLength = max(0, typedLength - 1)
        hasErrorFlash = false
    }

    func handleResetCurrentWord() {
        completeWorkItem?.cancel()
        completeWorkItem = nil
        typedLength = 0
        hasErrorFlash = false
    }

    func handleCharacterInput(_ char: Character) {
        guard let word = currentWord else { return }
        let chars = Array(word.word)
        guard typedLength < chars.count else { return }

        typingStarted = true
        lastKeystrokeTime = Date().timeIntervalSinceReferenceDate
        ensureClockTimerRunning()
        lastPressedKey = String(char).lowercased()

        let expected = chars[typedLength]
        let isCorrect = String(char).lowercased() == String(expected).lowercased()

        stats.totalKeystrokes += 1
        if isCorrect {
            stats.correctKeystrokes += 1
        } else {
            stats.wrongKeystrokes += 1
            stats.streak = 0
        }
        stats.accuracy = Int(round(Double(stats.correctKeystrokes) / Double(max(1, stats.totalKeystrokes)) * 100.0))
        let mins = max(Double(stats.elapsedSeconds) / 60.0, 0.05)
        stats.wpm = Int(round(Double(stats.correctKeystrokes) / 5.0 / mins))
        if stats.wpm >= 45 && stats.correctWords >= 3 {
            unlockBadge("speed_45")
        }

        if isCorrect {
            if settings.keySound {
                SoundManager.shared.playKeyClick(profile: settings.keySoundProfile, isBigKey: char == " ")
            }
            typedLength += 1
            if let rIdx = revealedHintIdx, typedLength > rIdx {
                revealedHintIdx = nil
            }
            hasErrorFlash = false
            recordDailyProgress(totalKeystrokes: 1, correctKeystrokes: 1)

            if typedLength >= chars.count {
                if settings.keySound {
                    SoundManager.shared.playSuccessChime()
                }
                let finalMistakes = mistakesInWord
                let finalHints = hintCount
                let durationMs = max(120, Int(Date().timeIntervalSince(wordStartTime) * 1000))
                let mode = practiceMode
                completeWorkItem?.cancel()
                let work = DispatchWorkItem { [weak self] in
                    self?.completeCurrentWord(word: word, mistakes: finalMistakes, hints: finalHints, durationMs: durationMs, mode: mode)
                }
                completeWorkItem = work
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14, execute: work)
            }
        } else {
            if settings.keySound {
                SoundManager.shared.playErrorBeep()
            }
            hasErrorFlash = true
            errorShakeToken += 1
            mistakesInWord += 1
            upsertNotebookWord(word, isMistake: true)
            recordDailyProgress(totalKeystrokes: 1, correctKeystrokes: 0, mistakeWord: word.word)

            errorFlashWorkItem?.cancel()
            let flashReset = DispatchWorkItem { [weak self] in
                self?.hasErrorFlash = false
            }
            errorFlashWorkItem = flashReset
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.26, execute: flashReset)
        }
    }

    private func completeCurrentWord(word: WordItem, mistakes: Int, hints: Int, durationMs: Int, mode: PracticeMode) {
        let nowMs = Date().timeIntervalSince1970 * 1000
        let lemma = MasteryEngine.normalizeLemma(word.word)

        var prevExposure: Double? = reviewEvents.last(where: { $0.lemma == lemma })?.reviewedAt
        if prevExposure == nil, let nb = notebook.first(where: { $0.lemma.lowercased() == lemma }) {
            if nb.addedAt < nowMs - 1000 {
                prevExposure = nb.firstIndependentPassAt ?? nb.addedAt
            }
        }

        let event = ReviewEvent(
            id: "ev-\(Int(nowMs))-\(UUID().uuidString.prefix(5))",
            wordId: word.id,
            word: word.word,
            lemma: lemma,
            profileId: learnerProfile.studentName.isEmpty ? "default" : learnerProfile.studentName,
            sourceTitle: word.sourceTitle ?? deckTitle,
            mode: mode,
            firstAttemptCorrect: mistakes == 0 && hints == 0,
            hintCount: hints,
            errorCount: mistakes,
            durationMs: durationMs,
            previousExposureAt: prevExposure,
            reviewedAt: nowMs
        )
        reviewEvents.append(event)
        if reviewEvents.count > 5000 {
            reviewEvents = Array(reviewEvents.suffix(5000))
        }

        let nextStreak = mistakes == 0 ? stats.streak + 1 : 0
        stats.streak = nextStreak
        stats.maxStreak = max(stats.maxStreak, nextStreak)
        stats.correctWords += 1
        if mistakes > 0 { stats.wrongWords += 1 }

        totalPracticed += 1
        if stats.correctWords >= 1 { unlockBadge("first_word") }
        if nextStreak >= 10 { unlockBadge("combo_10") }
        if totalPracticed >= 50 { unlockBadge("vocab_50") }
        if mode.isIndependent && mistakes == 0 && hints == 0 {
            unlockBadge("independent_master")
        }

        var reviewCleared = false
        if mistakes == 0 {
            let outcome = recordNotebookSuccess(wordStr: word.word, mode: mode, hintCount: hints)
            reviewCleared = outcome.reviewCleared
            if outcome.masteredNow || isNotebookDrill || isReviewSession {
                unlockBadge("notebook_clear")
            }
        }

        let flushSec = pendingClockSec
        pendingClockSec = 0
        recordDailyProgress(
            wordsPracticed: 1,
            reviewCleared: reviewCleared ? 1 : 0,
            elapsedSeconds: flushSec,
            streak: nextStreak
        )

        let wordAcc = max(0, Int(round(Double(word.word.count) / Double(max(1, word.word.count + mistakes)) * 100.0)))
        history.append(TaskProgressPoint(
            index: history.count + 1,
            word: word.word,
            cumulativeAccuracy: stats.accuracy,
            wordAccuracy: wordAcc,
            wpm: stats.wpm,
            mistakes: mistakes
        ))
        if history.count > 60 { history = Array(history.suffix(60)) }

        let totalLen = max(1, orderedWords.count)
        let prevGlobal = safeGlobalIndex
        let curGroup = prevGlobal / taskSize
        let curGroupLen = max(1, min(taskSize, totalLen - curGroup * taskSize))
        let inGroupIdx = prevGlobal % taskSize
        let nextGlobal = (prevGlobal + 1) % totalLen

        globalIndex = nextGlobal

        if inGroupIdx + 1 >= curGroupLen {
            unlockBadge("task_done")
            if isReviewSession && prevGlobal + 1 >= totalLen {
                let remaining = dueWords
                if !remaining.isEmpty {
                    words = remaining.map { $0.toWordItem() }
                    deckTitle = "艾宾浩斯补漏复测 (\(remaining.count) 词)"
                    globalIndex = 0
                    showToast("本轮完成！仍有 \(remaining.count) 个易错词待零错通过，已自动进入补漏复测")
                } else {
                    isReviewSession = false
                    showToast("已完成今日全部艾宾浩斯复习！记忆曲线已更新")
                }
            } else if totalTasks > 1 {
                if curGroup + 1 < totalTasks {
                    showToast("已完成第 \(curGroup + 1) 组，自动进入第 \(curGroup + 2) / \(totalTasks) 组")
                } else {
                    showToast("恭喜完成全部 \(totalTasks) 组（共 \(totalLen) 词），已回到第 1 组")
                }
            } else {
                showToast("已完成本组全部 \(curGroupLen) 个单词拼写")
            }
        }

        resetTypingForCurrentWord(autoSpeak: true)
        persistState()
    }

    // MARK: - Notebook & Retention Management (with Undo support)

    func toggleSaveNotebook(_ word: WordItem) {
        let key = word.word.lowercased()
        let lemma = MasteryEngine.normalizeLemma(key)
        if let idx = notebook.firstIndex(where: { $0.word.lowercased() == key || (lemma.count >= 3 && $0.lemma.lowercased() == lemma) }) {
            removeNotebookWord(wordId: notebook[idx].id)
        } else {
            upsertNotebookWord(word, isFavorite: true)
            showToast("已收藏「\(word.word)」到生词本")
        }
    }

    func upsertNotebookWord(_ word: WordItem, isMistake: Bool = false, isFavorite: Bool? = nil, tags: [String]? = nil) {
        let key = word.word.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let lemma = MasteryEngine.normalizeLemma(key)
        let nowMs = Date().timeIntervalSince1970 * 1000
        let todayStart = RetentionEngine.startOfLocalDayMs()

        let ctx = WordContextRecord(
            id: "ctx-\(Int(nowMs))-\(UUID().uuidString.prefix(4))",
            surfaceForm: word.word,
            sentence: word.sentence,
            sentenceTranslation: word.sentenceTranslation,
            meaning: word.meaning != "暂无释义" ? word.meaning : nil,
            sourceTitle: word.sourceTitle,
            sourceUrl: word.sourceUrl,
            capturedAt: nowMs
        )

        if let idx = notebook.firstIndex(where: { $0.word.lowercased() == key || (lemma.count >= 3 && $0.lemma.lowercased() == lemma) }) {
            var item = notebook[idx]
            item.surfaceForms = Array(Set(item.surfaceForms + [word.word])).prefix(12).map { $0 }
            item.contexts = MasteryEngine.mergeWordContexts(item.contexts, incoming: ctx)
            if let tags, !tags.isEmpty {
                item.tags = Array(Set(item.tags + tags)).prefix(10).map { $0 }
            }
            if item.meaning == "暂无释义" || item.meaning.isEmpty { item.meaning = word.meaning }
            if item.phoneticAmE.isEmpty { item.phoneticAmE = word.phoneticAmE }
            if item.phoneticBrE.isEmpty { item.phoneticBrE = word.phoneticBrE }
            if item.sentence.isEmpty { item.sentence = word.sentence }
            if let fav = isFavorite { item.isFavorite = fav }
            if isMistake {
                item.mistakeCount += 1
                item.correctStreak = 0
                item.isMastered = false
                item.verifiedMastered = false
                item.reviewStage = 0
                item.nextReviewAt = todayStart
                item.lastReviewedAt = nil
            }
            item.lastPracticedAt = nowMs
            notebook[idx] = item
            SpotlightIndexer.shared.indexWord(item)
        } else {
            let created = NotebookWordItem(
                id: word.id.isEmpty ? "nb-\(lemma)-\(Int(nowMs))" : word.id,
                word: word.word,
                syllables: word.syllables,
                phoneticAmE: word.phoneticAmE,
                phoneticBrE: word.phoneticBrE,
                pos: word.pos,
                meaning: word.meaning,
                sentence: word.sentence,
                sentenceTranslation: word.sentenceTranslation,
                passageTitle: word.passageTitle,
                passage: word.passage,
                passageTranslation: word.passageTranslation,
                aiContextNote: word.aiContextNote,
                sourceTitle: word.sourceTitle,
                sourceUrl: word.sourceUrl,
                difficulty: word.difficulty,
                frequency: word.frequency,
                lemma: lemma.isEmpty ? key : lemma,
                surfaceForms: [word.word],
                contexts: MasteryEngine.mergeWordContexts([], incoming: ctx),
                tags: tags ?? [],
                mistakeCount: isMistake ? 1 : 0,
                correctStreak: 0,
                isFavorite: isFavorite ?? !isMistake,
                addedAt: nowMs,
                lastPracticedAt: nowMs,
                isMastered: false,
                verifiedMastered: false,
                firstIndependentPassAt: nil,
                lastIndependentPassAt: nil,
                reviewStage: 0,
                nextReviewAt: todayStart,
                lastReviewedAt: nil
            )
            notebook.insert(created, at: 0)
            SpotlightIndexer.shared.indexWord(created)
        }
        persistState()
    }

    private func recordNotebookSuccess(wordStr: String, mode: PracticeMode, hintCount: Int) -> (masteredNow: Bool, reviewCleared: Bool) {
        let key = wordStr.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let lemma = MasteryEngine.normalizeLemma(key)
        guard let idx = notebook.firstIndex(where: { $0.word.lowercased() == key || (lemma.count >= 3 && $0.lemma.lowercased() == lemma) }) else {
            return (false, false)
        }

        let now = Date()
        let nowMs = now.timeIntervalSince1970 * 1000
        let todayStart = RetentionEngine.startOfLocalDayMs(for: now)
        var item = notebook[idx]
        let wasDue = RetentionEngine.isWordDueToday(item, now: now)
        let alreadyReviewedToday = (item.lastReviewedAt ?? 0) >= todayStart
        let shouldAdvance = !item.isMastered && !alreadyReviewedToday && (wasDue || isReviewSession || item.reviewStage == 0)

        let nextStage = shouldAdvance ? min(RetentionEngine.maxStage, item.reviewStage + 1) : item.reviewStage
        let isNowMastered = item.isMastered || nextStage >= RetentionEngine.maxStage
        let masteredNow = !item.isMastered && isNowMastered
        let passedIndependently = mode.isIndependent && hintCount == 0

        item.correctStreak += 1
        item.isMastered = isNowMastered
        item.verifiedMastered = item.verifiedMastered || passedIndependently
        if passedIndependently {
            if item.firstIndependentPassAt == nil { item.firstIndependentPassAt = nowMs }
            item.lastIndependentPassAt = nowMs
        }
        item.reviewStage = isNowMastered ? RetentionEngine.maxStage : nextStage
        if isNowMastered {
            item.nextReviewAt = nil
        } else if shouldAdvance {
            let days = RetentionEngine.intervalDays[min(nextStage, RetentionEngine.intervalDays.count - 1)]
            item.nextReviewAt = RetentionEngine.addLocalDaysMs(from: now, days: max(1, days))
        }
        if shouldAdvance { item.lastReviewedAt = nowMs }
        item.lastPracticedAt = nowMs
        notebook[idx] = item
        return (masteredNow, wasDue && shouldAdvance)
    }

    func toggleMastered(wordId: String) {
        guard let idx = notebook.firstIndex(where: { $0.id == wordId }) else { return }
        let next = !notebook[idx].isMastered
        notebook[idx].isMastered = next
        notebook[idx].reviewStage = next ? RetentionEngine.maxStage : 0
        notebook[idx].nextReviewAt = next ? nil : RetentionEngine.startOfLocalDayMs()
        if !next { notebook[idx].lastReviewedAt = nil }
        SpotlightIndexer.shared.indexWord(notebook[idx])
        persistState()
    }

    func removeNotebookWord(wordId: String) {
        guard let idx = notebook.firstIndex(where: { $0.id == wordId }) else { return }
        let removed = notebook.remove(at: idx)
        lastDeletedEntry = (removed, idx)
        SpotlightIndexer.shared.removeWord(id: removed.id)
        persistState()

        undoManager?.registerUndo(withTarget: self) { target in
            Task { @MainActor in
                target.restoreNotebookWord(removed, at: idx)
            }
        }
        undoManager?.setActionName("删除生词「\(removed.word)」")

        showToast("已将「\(removed.word)」移出生词本", actionTitle: "撤销") { [weak self] in
            self?.restoreNotebookWord(removed, at: idx)
        }
    }

    func restoreNotebookWord(_ item: NotebookWordItem, at index: Int) {
        guard !notebook.contains(where: { $0.id == item.id }) else { return }
        let safeIdx = max(0, min(index, notebook.count))
        notebook.insert(item, at: safeIdx)
        lastDeletedEntry = nil
        SpotlightIndexer.shared.indexWord(item)
        persistState()
        showToast("已恢复「\(item.word)」至生词本")
    }

    func updateWordTags(wordId: String, tags: [String]) {
        guard let idx = notebook.firstIndex(where: { $0.id == wordId }) else { return }
        let clean = Array(Set(tags.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty })).prefix(10).map { $0 }
        notebook[idx].tags = clean
        persistState()
    }

    func importWordsToNotebook(_ list: [WordItem], tag: String? = nil) {
        for w in list {
            upsertNotebookWord(w, isFavorite: true, tags: tag.map { [$0] })
        }
        showToast("已导入并归一化 \(list.count) 个词汇至生词本")
    }

    func enrichCurrentWordWithAI() async throws {
        guard let w = currentWord else { return }
        let res: (meaning: String, contextNote: String)
        let sourceTag: String

        // Tier 1 (WWDC26 P1-4): Prefer Apple on-device FoundationModels (zero API key, 100% local privacy)
        if settings.useOnDeviceAI && OnDeviceIntelligence.shared.currentStatus().isAvailable {
            res = try await OnDeviceIntelligence.shared.explainWordInContext(word: w.word, sentence: w.sentence)
            sourceTag = "Apple 端侧模型"
        } else if isExternalBYOKAllowed {
            // Tier 2: Optional user-supplied BYOK endpoint (gated by parental toggle in Guided mode)
            res = try await DictionaryEngine.shared.fetchByokContextDefinition(
                word: w.word,
                sentence: w.sentence,
                config: settings.byokAi
            )
            sourceTag = settings.byokAi.provider.label
        } else {
            throw NSError(
                domain: "Fountype",
                code: 503,
                userInfo: [NSLocalizedDescriptionKey: OnDeviceIntelligence.shared.currentStatus().label]
            )
        }

        if let idx = words.firstIndex(where: { $0.id == w.id }) {
            if !res.meaning.isEmpty { words[idx].meaning = res.meaning }
            words[idx].aiContextNote = res.contextNote
        }
        showToast("已由 \(sourceTag) 补全语境释义")
    }

    // MARK: - Daily Check-in & Badges

    private func recordDailyProgress(
        wordsPracticed: Int = 0,
        reviewCleared: Int = 0,
        totalKeystrokes: Int = 0,
        correctKeystrokes: Int = 0,
        elapsedSeconds: Int = 0,
        streak: Int = 0,
        mistakeWord: String? = nil
    ) {
        let key = RetentionEngine.localDateKey()
        var rec = checkIns[key] ?? DailyCheckInRecord(
            date: key, wordsPracticed: 0, reviewCleared: 0,
            correctKeystrokes: 0, totalKeystrokes: 0,
            elapsedSeconds: 0, maxStreak: 0, mistakeWords: [:]
        )
        rec.wordsPracticed += wordsPracticed
        rec.reviewCleared += reviewCleared
        rec.totalKeystrokes += totalKeystrokes
        rec.correctKeystrokes += correctKeystrokes
        rec.elapsedSeconds += elapsedSeconds
        rec.maxStreak = max(rec.maxStreak, streak)
        if let mw = mistakeWord {
            rec.mistakeWords[mw, default: 0] += 1
        }
        checkIns[key] = rec
    }

    private func unlockBadge(_ id: String) {
        guard let idx = badges.firstIndex(where: { $0.id == id }), !badges[idx].unlocked else { return }
        badges[idx].unlocked = true
        showToast("解锁成就徽章：\(badges[idx].name)")
        persistState()
    }

    func dismissDailyPlanForToday() {
        dailyPlanDismissedDate = RetentionEngine.localDateKey()
        isDailyPlanPresented = false
        persistState()
    }

    // MARK: - Backup & Restore

    var currentBackupPayload: WordKeyBackupPayload {
        WordKeyBackupPayload(
            settings: settings,
            notebook: notebook,
            reviewEvents: reviewEvents,
            checkIns: checkIns,
            badges: badges,
            history: history,
            totalPracticed: totalPracticed,
            learnerProfile: learnerProfile
        )
    }

    func importBackup(_ file: WordKeyBackupFile, mode: BackupImportMode) {
        let finalPayload: WordKeyBackupPayload
        switch mode {
        case .merge:
            finalPayload = RetentionEngine.mergeBackup(current: currentBackupPayload, incoming: file.payload)
        case .overwrite:
            var restoredSettings = file.payload.settings ?? settings
            restoredSettings.byokAi.apiKey = settings.byokAi.apiKey
            let unlockedIds = Set(file.payload.badges.filter { $0.unlocked }.map { $0.id })
            let restoredBadges = OfficialCatalog.defaultBadges.map { def in
                var c = def
                c.unlocked = unlockedIds.contains(def.id)
                return c
            }
            finalPayload = WordKeyBackupPayload(
                settings: restoredSettings,
                notebook: file.payload.notebook,
                reviewEvents: Array((file.payload.reviewEvents ?? []).suffix(5000)),
                checkIns: file.payload.checkIns,
                badges: restoredBadges,
                history: Array(file.payload.history.suffix(60)),
                totalPracticed: file.payload.totalPracticed,
                learnerProfile: file.payload.learnerProfile
            )
            stats = TypingStats()
            typingStarted = false
            isReviewSession = false
        }

        if let s = finalPayload.settings { settings = s }
        notebook = finalPayload.notebook
        reviewEvents = finalPayload.reviewEvents ?? []
        checkIns = finalPayload.checkIns
        badges = finalPayload.badges
        history = finalPayload.history
        totalPracticed = finalPayload.totalPracticed
        learnerProfile = finalPayload.learnerProfile
        SpotlightIndexer.shared.reindexAll(notebook)
        persistState()

        showToast("已完成\(mode == .merge ? "智能合并" : "完整覆盖")：当前共 \(notebook.count) 条词汇")
    }
}
