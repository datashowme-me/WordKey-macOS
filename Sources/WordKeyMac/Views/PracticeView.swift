import SwiftUI
import AppKit

/// Captures physical macOS keyboard typing without requiring a focused TextField,
/// while yielding whenever a TextField/NSTextView is editing or any modal/palette is open.
private struct KeyEventCaptureBridge: NSViewRepresentable {
    let isEnabled: Bool
    let onChar: (Character) -> Void
    let onBackspace: () -> Void
    let onTab: () -> Void
    let onEscape: () -> Void

    final class Coordinator {
        var monitor: Any?
        var isEnabled: Bool = true
        var onChar: (Character) -> Void = { _ in }
        var onBackspace: () -> Void = {}
        var onTab: () -> Void = {}
        var onEscape: () -> Void = {}

        deinit {
            if let monitor { NSEvent.removeMonitor(monitor) }
        }
    }

    func makeCoordinator() -> Coordinator {
        let coord = Coordinator()
        coord.isEnabled = isEnabled
        coord.onChar = onChar
        coord.onBackspace = onBackspace
        coord.onTab = onTab
        coord.onEscape = onEscape

        coord.monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak coord] event in
            guard let coord, coord.isEnabled else { return event }
            let mods = event.modifierFlags.intersection([.command, .control, .option])
            if !mods.isEmpty { return event }
            if let responder = NSApp.keyWindow?.firstResponder, responder is NSTextView {
                return event
            }

            switch event.keyCode {
            case 48: coord.onTab(); return nil
            case 53: coord.onEscape(); return nil
            case 51: coord.onBackspace(); return nil
            default: break
            }

            if let chars = event.characters, chars.count == 1, let ch = chars.first {
                let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " '-.,/"))
                if let scalar = ch.unicodeScalars.first, allowed.contains(scalar) {
                    coord.onChar(ch)
                    return nil
                }
            }
            return event
        }
        return coord
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.isEnabled = isEnabled
        context.coordinator.onChar = onChar
        context.coordinator.onBackspace = onBackspace
        context.coordinator.onTab = onTab
        context.coordinator.onEscape = onEscape
    }

    func makeNSView(context: Context) -> NSView {
        let v = NSView(frame: .zero)
        v.isHidden = true
        return v
    }
}

struct PracticeView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.colorScheme) private var scheme

    @State private var showPassage = false
    @State private var showPassageCn = true
    @State private var isSpeakingPassage = false
    @State private var isLoadingAI = false
    @State private var aiErrorMessage = ""

    private var word: WordItem? { store.currentWord }
    private var isGuided: Bool { store.isGuidedProfile }

    var body: some View {
        ZStack {
            WKTheme.canvas(scheme).ignoresSafeArea()

            KeyEventCaptureBridge(
                isEnabled: store.activeSection == .practice && !store.isAnySheetOpen,
                onChar: { store.handleCharacterInput($0) },
                onBackspace: { store.handleBackspace() },
                onTab: { store.playCurrentWordAudio() },
                onEscape: { store.handleResetCurrentWord() }
            )
            .frame(width: 0, height: 0)

            VStack(spacing: 0) {
                unifiedMinimalToolbar
                Divider().overlay(WKTheme.border(scheme).opacity(0.65))

                ScrollView {
                    VStack(spacing: isGuided ? 18 : 22) {
                        if isGuided {
                            guidedStreakHeader
                        }

                        if let word {
                            wordStage(word: word)
                            dotProgressRow
                            if store.settings.fingerHints {
                                KeyboardFingerGuideView(
                                    targetChar: store.nextExpectedCharacter,
                                    hasErrorFlash: store.hasErrorFlash,
                                    profile: store.settings.workspaceProfile
                                )
                                .frame(maxWidth: isGuided ? 800 : 720)
                            }
                            if word.passage != nil {
                                passageCard(word: word)
                                    .frame(maxWidth: 780)
                            }
                        } else {
                            emptyDeckState
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, isGuided ? 18 : 28)
                    .padding(.bottom, 26)
                    .frame(maxWidth: 920)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .onChange(of: store.currentWord?.id) { _, _ in
            isSpeakingPassage = false
            aiErrorMessage = ""
        }
    }

    // MARK: - Unified Minimal Top Bar (Concept Board Screens 01, 02, 04)

    private var unifiedMinimalToolbar: some View {
        HStack(spacing: 10) {
            // Group prev/next chevrons
            HStack(spacing: 2) {
                Button {
                    store.jumpToTask(store.currentTaskIndex - 1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .disabled(store.currentTaskIndex <= 0)
                .foregroundStyle(store.currentTaskIndex <= 0 ? WKTheme.muted(scheme).opacity(0.35) : WKTheme.muted(scheme))

                Button {
                    store.jumpToTask(store.currentTaskIndex + 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .disabled(store.currentTaskIndex >= store.totalTasks - 1)
                .foregroundStyle(store.currentTaskIndex >= store.totalTasks - 1 ? WKTheme.muted(scheme).opacity(0.35) : WKTheme.muted(scheme))
            }

            // Deck & Group Status Pill
            Menu {
                Button("WordKey 精选核心词表 (12 词)") {
                    Task { await store.loadDictionary(dictId: "starter") }
                }
                Divider()
                ForEach(OfficialCatalog.dictionaries) { dict in
                    Button {
                        Task { await store.loadDictionary(dictId: dict.id) }
                    } label: {
                        HStack {
                            Text("\(dict.shortTitle) · \(dict.wordCountApprox) 词")
                            if store.activeDictId == dict.id { Image(systemName: "checkmark") }
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(store.deckTitle)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(WKTheme.ink(scheme))
                        .lineLimit(1)
                    if store.totalTasks > 1 {
                        Text("· 第 \(store.currentTaskIndex + 1)/\(store.totalTasks) 组")
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(WKTheme.muted(scheme))
                    }
                    if store.loadingDictId != nil {
                        ProgressView().controlSize(.mini)
                    } else {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(WKTheme.muted(scheme))
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(WKTheme.subtleSurface(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            .buttonStyle(.plain)

            // 5-Mode Compact Segmented Pills
            HStack(spacing: 2) {
                ForEach(PracticeMode.allCases) { mode in
                    let selected = store.practiceMode == mode
                    Button {
                        store.practiceMode = mode
                        store.showToast("已切换至「\(mode.label)」模式")
                    } label: {
                        Text(mode.label)
                            .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                            .padding(.horizontal, 8.5)
                            .padding(.vertical, 4)
                            .background(selected ? WKTheme.accent(scheme) : Color.clear)
                            .foregroundStyle(selected ? .white : WKTheme.muted(scheme))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .help(mode.subtitle)
                }
            }
            .padding(2.5)
            .background(WKTheme.subtleSurface(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            Spacer()

            // Inline Calm Telemetry (Screen 01 / 02: "64 WPM · 98% Acc")
            HStack(spacing: 10) {
                Text("\(store.stats.wpm) WPM")
                Text("·").foregroundStyle(WKTheme.border(scheme))
                Text("\(store.stats.accuracy)% 正确")
                if store.stats.streak >= 3 {
                    Text("·").foregroundStyle(WKTheme.border(scheme))
                    Text("🔥 \(store.stats.streak)")
                        .foregroundStyle(WKTheme.amber)
                }
            }
            .font(.system(size: 11.5, weight: .medium, design: .monospaced))
            .foregroundStyle(WKTheme.muted(scheme))

            // Quick Actions
            HStack(spacing: 6) {
                Button {
                    store.reshuffleDeck()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
                .foregroundStyle(WKTheme.muted(scheme))
                .help("重新随机打乱词序")

                Button {
                    store.settings.fingerHints.toggle()
                } label: {
                    Image(systemName: store.settings.fingerHints ? "keyboard.fill" : "keyboard")
                        .font(.system(size: 12))
                        .foregroundStyle(store.settings.fingerHints ? WKTheme.accent(scheme) : WKTheme.muted(scheme))
                }
                .buttonStyle(.plain)
                .help("显示/隐藏虚拟键盘")

                Button {
                    store.isWorksheetPresented = true
                } label: {
                    Image(systemName: "printer")
                        .font(.system(size: 12))
                        .foregroundStyle(WKTheme.muted(scheme))
                }
                .buttonStyle(.plain)
                .help("A4 默写单打印预览 (⌘P)")
            }
            .padding(.leading, 4)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }

    // MARK: - Guided Mode Daily Streak Star Banner (Screen 04)

    private var guidedStreakHeader: some View {
        let groupCount = max(1, store.currentTaskWords.count)
        let currentPos = min(groupCount, store.localWordIndex + 1)
        let starCount = min(10, groupCount)
        let filledStars = min(starCount, store.localWordIndex)

        return VStack(spacing: 6) {
            Text("连续打卡 \(store.streakSummary.currentStreak) 天 · 本组第 \(currentPos) / \(groupCount) 词")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(WKTheme.muted(scheme))

            HStack(spacing: 5) {
                ForEach(0..<starCount, id: \.self) { idx in
                    Image(systemName: idx < filledStars ? "star.fill" : (idx == filledStars ? "star.leadinghalf.filled" : "star"))
                        .font(.system(size: 13))
                        .foregroundStyle(idx <= filledStars ? WKTheme.amber : WKTheme.border(scheme))
                }
            }
        }
    }

    // MARK: - Main Word Stage (Adapts cleanly between Focus Paper/Ink & Guided Student)

    private func wordStage(word: WordItem) -> some View {
        let isSaved = store.isSavedInNotebook(word)

        return VStack(spacing: isGuided ? 14 : 16) {
            // Subtle Top Context Badge (replaces AI cartoon in Guided mode cleanly)
            HStack(spacing: 8) {
                if store.isReviewSession {
                    Label("艾宾浩斯复习", systemImage: "brain.head.profile")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(WKTheme.amber.opacity(0.14))
                        .foregroundStyle(WKTheme.amber)
                        .clipShape(Capsule())
                }
                if let src = word.sourceTitle, !src.isEmpty {
                    Text(src)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(WKTheme.muted(scheme))
                }
                if isGuided, !word.pos.isEmpty {
                    Text(word.pos)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(WKTheme.accent(scheme).opacity(0.12))
                        .foregroundStyle(WKTheme.accent(scheme))
                        .clipShape(Capsule())
                }
            }

            // Hero Character-by-Character Word Typography
            wordCharactersView(word: word)
                .padding(.top, isGuided ? 6 : 16)
                .padding(.bottom, 4)
                .modifier(ShakeEffect(animatableData: CGFloat(store.errorShakeToken)))
                .animation(.easeInOut(duration: 0.22), value: store.errorShakeToken)

            // Phonetic + Syllables + Audio Replay (Tab)
            HStack(spacing: 10) {
                Button {
                    store.playCurrentWordAudio()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "speaker.wave.2")
                            .font(.system(size: 12.5))
                            .foregroundStyle(WKTheme.accent(scheme))
                        let phon = word.phonetic(for: store.settings.accent)
                        if store.settings.showPhonetic && !phon.isEmpty && store.practiceMode != .dictation {
                            Text("\(store.settings.accent.shortLabel) \(phon)")
                                .font(.system(size: 13.5, weight: .regular, design: .monospaced))
                                .foregroundStyle(WKTheme.muted(scheme))
                        } else {
                            Text("播放发音")
                                .font(.system(size: 12.5))
                                .foregroundStyle(WKTheme.muted(scheme))
                        }
                    }
                }
                .buttonStyle(.plain)
                .help("按 Tab 键重播发音")

                if let syl = word.syllables, !syl.isEmpty, !store.practiceMode.hidesWord {
                    Text("·")
                        .foregroundStyle(WKTheme.border(scheme))
                    Text(syl)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(WKTheme.accent(scheme))
                }
            }

            // Meaning Display
            if store.practiceMode == .dictation && !store.peekMeaningInDictation {
                Button {
                    store.peekMeaningInDictation = true
                } label: {
                    Label("听音拼写 · 点击查看中文释义", systemImage: "eye")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(WKTheme.muted(scheme))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(WKTheme.subtleSurface(scheme))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            } else if store.settings.showMeaning || store.practiceMode != .copy {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    if !isGuided && !word.pos.isEmpty {
                        Text(word.pos)
                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .foregroundStyle(WKTheme.accent(scheme))
                    }
                    Text(word.meaning)
                        .font(.system(size: isGuided ? 18 : 16, weight: .medium))
                        .foregroundStyle(WKTheme.ink(scheme).opacity(0.88))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 24)
            }

            // Context Cloze / Example Sentence
            if !word.sentence.isEmpty {
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        let shownSentence = (store.practiceMode == .context || store.practiceMode == .exam)
                            ? (MasteryEngine.buildContextCloze(word: word) ?? word.sentence)
                            : word.sentence
                        Text(shownSentence)
                            .font(.system(size: 13.5))
                            .foregroundStyle(WKTheme.muted(scheme))
                            .multilineTextAlignment(.center)
                        if store.practiceMode != .exam {
                            Button {
                                SoundManager.shared.speakText(word.sentence, accent: store.settings.accent, rate: max(0.8, store.settings.audioRate * 0.95))
                            } label: {
                                Image(systemName: "play.circle")
                                    .font(.system(size: 14))
                                    .foregroundStyle(WKTheme.accent(scheme))
                            }
                            .buttonStyle(.plain)
                            .help("朗读例句")
                        }
                    }
                    if let cn = word.sentenceTranslation, !cn.isEmpty {
                        Text(cn)
                            .font(.system(size: 12))
                            .foregroundStyle(WKTheme.muted(scheme).opacity(0.8))
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(WKTheme.subtleSurface(scheme).opacity(0.55))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            }

            // Optional AI Context Note
            if let note = word.aiContextNote, !note.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles").foregroundStyle(WKTheme.accent(scheme))
                    Text(note).font(.system(size: 12.5))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(WKTheme.accent(scheme).opacity(0.1))
                .clipShape(Capsule())
            }

            // Subtle Secondary Controls Row
            HStack(spacing: 14) {
                if store.practiceMode.hidesWord && store.practiceMode != .exam {
                    Button {
                        store.revealSingleLetterHint()
                    } label: {
                        Label("提示 1 字母", systemImage: "lightbulb")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(WKTheme.amber)
                }

                Button {
                    store.toggleSaveNotebook(word)
                } label: {
                    Label(isSaved ? "已收藏" : "收藏生词", systemImage: isSaved ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(isSaved ? WKTheme.amber : WKTheme.muted(scheme))
                }
                .buttonStyle(.plain)

                Button {
                    store.skipCurrentWord()
                } label: {
                    Label("跳过 (⌘→)", systemImage: "forward.end")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(WKTheme.muted(scheme))
                }
                .buttonStyle(.plain)

                if word.aiContextNote == nil && store.settings.byokAi.enabled && !store.settings.byokAi.apiKey.isEmpty {
                    Button {
                        isLoadingAI = true
                        aiErrorMessage = ""
                        Task {
                            do { try await store.enrichCurrentWordWithAI() }
                            catch { aiErrorMessage = error.localizedDescription }
                            isLoadingAI = false
                        }
                    } label: {
                        HStack(spacing: 4) {
                            if isLoadingAI { ProgressView().controlSize(.mini) }
                            else { Image(systemName: "sparkles") }
                            Text("AI 语境")
                                .font(.system(size: 11.5, weight: .medium))
                        }
                        .foregroundStyle(WKTheme.accent(scheme))
                    }
                    .buttonStyle(.plain)
                    .disabled(isLoadingAI)
                }
            }
            .padding(.top, 2)

            if !aiErrorMessage.isEmpty {
                Text(aiErrorMessage)
                    .font(.system(size: 11.5))
                    .foregroundStyle(WKTheme.crimson)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, isGuided ? 14 : 18)
    }

    private func wordCharactersView(word: WordItem) -> some View {
        let chars = Array(word.word)
        let fontSize: CGFloat = chars.count > 16 ? 38 : (chars.count > 12 ? 48 : 58)

        return HStack(spacing: 2) {
            ForEach(Array(chars.enumerated()), id: \.offset) { idx, ch in
                let isTyped = idx < store.typedLength
                let isCurrent = idx == store.typedLength
                let isRevealedHint = store.revealedHintIdx == idx
                let shouldMask = store.practiceMode.hidesWord && !isTyped && !isRevealedHint && ch != " " && ch != "-" && ch != "'"

                HStack(spacing: 0) {
                    // Screen 02 Dark Ink vertical caret in Focus Mode
                    if !isGuided && isCurrent {
                        RoundedRectangle(cornerRadius: 1)
                            .fill(store.hasErrorFlash ? WKTheme.crimson : WKTheme.accent(scheme))
                            .frame(width: 2.5, height: fontSize * 0.85)
                            .padding(.trailing, 2)
                    }

                    VStack(spacing: 5) {
                        Text(shouldMask ? "•" : (ch == " " ? "␣" : String(ch)))
                            .font(WKTheme.wordFont(store.settings.wordFont, size: fontSize, profile: store.settings.workspaceProfile))
                            .foregroundStyle(
                                isTyped
                                    ? WKTheme.accent(scheme)
                                    : (isCurrent
                                        ? (store.hasErrorFlash ? WKTheme.crimson : (isGuided ? WKTheme.activeBlue : WKTheme.ink(scheme).opacity(0.6)))
                                        : (isRevealedHint ? WKTheme.amber : WKTheme.muted(scheme).opacity(0.42)))
                            )
                            .frame(minWidth: ch == " " ? 20 : nil)

                        // Refined thin underline progress (Screen 01)
                        Capsule()
                            .fill(
                                isTyped
                                    ? WKTheme.accent(scheme).opacity(0.55)
                                    : (isCurrent && isGuided ? WKTheme.activeBlue : Color.clear)
                            )
                            .frame(width: ch == " " ? 18 : max(14, fontSize * 0.48), height: 2.5)
                    }
                }
            }
        }
    }

    // MARK: - Minimal Dot Progress Row (Screen 01: "Word 7 of 20" + dots)

    private var dotProgressRow: some View {
        let groupCount = max(1, store.currentTaskWords.count)
        let currentPos = min(groupCount, store.localWordIndex + 1)
        let visibleDots = min(groupCount, 20)

        return VStack(spacing: 6) {
            Text("Word \(currentPos) of \(groupCount)  ·  Tab 听音 · Esc 重写 · ⌘K 命令面板")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(WKTheme.muted(scheme).opacity(0.8))

            HStack(spacing: 5) {
                ForEach(0..<visibleDots, id: \.self) { idx in
                    let activeDot = Int(Double(store.localWordIndex) / Double(groupCount) * Double(visibleDots))
                    Circle()
                        .fill(
                            idx < activeDot
                                ? WKTheme.accent(scheme)
                                : (idx == activeDot ? WKTheme.accent(scheme).opacity(0.6) : WKTheme.border(scheme))
                        )
                        .frame(width: idx == activeDot ? 6.5 : 5, height: idx == activeDot ? 6.5 : 5)
                }
            }
        }
    }

    // MARK: - Synchronized Bilingual Passage

    private func passageCard(word: WordItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { showPassage.toggle() }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "book.pages")
                            .foregroundStyle(WKTheme.accent(scheme))
                        Text("同步语境短文：\(word.passageTitle ?? "主题阅读")")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(WKTheme.ink(scheme))
                        Image(systemName: showPassage ? "chevron.up" : "chevron.down")
                            .font(.system(size: 10.5))
                            .foregroundStyle(WKTheme.muted(scheme))
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                if showPassage {
                    Button(showPassageCn ? "隐藏译文" : "显示译文") {
                        showPassageCn.toggle()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button {
                        if isSpeakingPassage {
                            SoundManager.shared.stopPlayback()
                            isSpeakingPassage = false
                        } else if let text = word.passage {
                            isSpeakingPassage = true
                            SoundManager.shared.speakText(text, accent: store.settings.accent, rate: max(0.82, store.settings.audioRate * 0.94)) {
                                isSpeakingPassage = false
                            }
                        }
                    } label: {
                        Label(isSpeakingPassage ? "停止" : "朗读", systemImage: isSpeakingPassage ? "stop.fill" : "speaker.wave.2")
                            .font(.system(size: 11.5))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            if showPassage, let text = word.passage {
                Text(highlightedPassage(text: text, target: word.word))
                    .font(.system(size: 14, design: .serif))
                    .lineSpacing(6)
                    .foregroundStyle(WKTheme.ink(scheme))
                    .textSelection(.enabled)

                if showPassageCn, let cn = word.passageTranslation, !cn.isEmpty {
                    Text(cn)
                        .font(.system(size: 12.5))
                        .lineSpacing(5)
                        .foregroundStyle(WKTheme.muted(scheme))
                }
            }
        }
        .wkCard(padding: 14, cornerRadius: 12)
    }

    private func highlightedPassage(text: String, target: String) -> AttributedString {
        var attr = AttributedString(text)
        let clean = target.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return attr }
        let escaped = NSRegularExpression.escapedPattern(for: clean)
        guard let regex = try? NSRegularExpression(pattern: "\\b\(escaped)(?:s|es|ed|ing)?\\b", options: [.caseInsensitive]) else {
            return attr
        }
        let ns = text as NSString
        for m in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            if let range = Range(m.range, in: text), let attrRange = Range(range, in: attr) {
                attr[attrRange].foregroundColor = WKTheme.accent(scheme)
                attr[attrRange].font = .system(size: 14, weight: .bold, design: .serif)
                attr[attrRange].underlineStyle = .single
            }
        }
        return attr
    }

    private var emptyDeckState: some View {
        VStack(spacing: 12) {
            Image(systemName: "text.book.closed")
                .font(.system(size: 36))
                .foregroundStyle(WKTheme.muted(scheme))
            Text("当前词表为空")
                .font(.headline)
            Button("载入精选核心词表") {
                Task { await store.loadDictionary(dictId: "starter") }
            }
            .buttonStyle(.borderedProminent)
            .tint(WKTheme.emerald)
        }
        .frame(maxWidth: .infinity)
        .wkCard(padding: 40)
    }
}
