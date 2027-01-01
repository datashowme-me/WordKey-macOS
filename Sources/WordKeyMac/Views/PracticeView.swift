import SwiftUI
import AppKit

/// Captures physical macOS keyboard typing without requiring a focused TextField,
/// while automatically yielding whenever a TextField/NSTextView is editing or a sheet is open.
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
            if let monitor {
                NSEvent.removeMonitor(monitor)
            }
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
            // Yield if any modifier shortcut is pressed (Cmd / Ctrl / Opt)
            let mods = event.modifierFlags.intersection([.command, .control, .option])
            if !mods.isEmpty { return event }

            // Yield if user is currently typing inside a TextField / TextEditor / SearchField
            if let responder = NSApp.keyWindow?.firstResponder, responder is NSTextView {
                return event
            }

            switch event.keyCode {
            case 48: // Tab
                coord.onTab()
                return nil
            case 53: // Escape
                coord.onEscape()
                return nil
            case 51: // Delete / Backspace
                coord.onBackspace()
                return nil
            default:
                break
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

    var body: some View {
        ZStack {
            WKTheme.canvas(scheme).ignoresSafeArea()

            // Native zero-latency keystroke monitor
            KeyEventCaptureBridge(
                isEnabled: store.activeSection == .practice && !store.isAnySheetOpen,
                onChar: { store.handleCharacterInput($0) },
                onBackspace: { store.handleBackspace() },
                onTab: { store.playCurrentWordAudio() },
                onEscape: { store.handleResetCurrentWord() }
            )
            .frame(width: 0, height: 0)

            ScrollView {
                VStack(spacing: 18) {
                    controlBar
                    progressStrip
                    if let word {
                        mainWordStage(word: word)
                        if store.settings.fingerHints {
                            KeyboardFingerGuideView(
                                targetChar: store.nextExpectedCharacter,
                                hasErrorFlash: store.hasErrorFlash
                            )
                            .frame(maxWidth: 820)
                        }
                        if word.passage != nil {
                            passageCard(word: word)
                        }
                    } else {
                        emptyDeckState
                    }
                    sessionFooterStrip
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 18)
                .frame(maxWidth: 960)
                .frame(maxWidth: .infinity)
            }
        }
        .onChange(of: store.currentWord?.id) { _, _ in
            isSpeakingPassage = false
            aiErrorMessage = ""
        }
    }

    // MARK: - Top Control Bar

    private var controlBar: some View {
        HStack(spacing: 12) {
            // Deck Selector Menu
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
                            if store.activeDictId == dict.id {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "books.vertical.fill")
                        .foregroundStyle(WKTheme.accent(scheme))
                    Text(store.deckTitle)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                    if store.loadingDictId != nil {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(WKTheme.muted(scheme))
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(WKTheme.surface(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(WKTheme.border(scheme), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            // 5 Practice Modes Segmented Bar
            HStack(spacing: 3) {
                ForEach(PracticeMode.allCases) { mode in
                    let selected = store.practiceMode == mode
                    Button {
                        store.practiceMode = mode
                        store.showToast("已切换至「\(mode.label)」模式")
                    } label: {
                        Text(mode.label)
                            .font(.system(size: 12, weight: selected ? .bold : .medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(selected ? WKTheme.accent(scheme) : Color.clear)
                            .foregroundStyle(selected ? Color.white : WKTheme.muted(scheme))
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .help(mode.subtitle)
                }
            }
            .padding(3)
            .background(WKTheme.subtleSurface(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(WKTheme.border(scheme), lineWidth: 1)
            )

            Spacer()

            // Group Stepper
            if store.totalTasks > 1 {
                HStack(spacing: 4) {
                    Button {
                        store.jumpToTask(store.currentTaskIndex - 1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(store.currentTaskIndex <= 0)

                    Text("第 \(store.currentTaskIndex + 1)/\(store.totalTasks) 组")
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(WKTheme.muted(scheme))
                        .padding(.horizontal, 4)

                    Button {
                        store.jumpToTask(store.currentTaskIndex + 1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(store.currentTaskIndex >= store.totalTasks - 1)
                }
            }

            // Quick Reshuffle
            Button {
                store.reshuffleDeck()
            } label: {
                Image(systemName: "shuffle")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .help("随机打乱词序")

            // Quick Finger Guide Toggle
            Button {
                store.settings.fingerHints.toggle()
            } label: {
                Image(systemName: store.settings.fingerHints ? "keyboard.fill" : "keyboard")
                    .foregroundStyle(store.settings.fingerHints ? WKTheme.accent(scheme) : WKTheme.muted(scheme))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .help("显示/隐藏十指盲打指法键盘")

            // Quick Print A4 Worksheet
            Button {
                store.isWorksheetPresented = true
            } label: {
                Label("A4 默写单", systemImage: "printer")
                    .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    // MARK: - Progress Strip

    private var progressStrip: some View {
        let groupCount = max(1, store.currentTaskWords.count)
        let currentPos = min(groupCount, store.localWordIndex + 1)
        let ratio = Double(store.localWordIndex) / Double(groupCount)

        return VStack(spacing: 6) {
            HStack {
                HStack(spacing: 8) {
                    if store.isReviewSession {
                        Label("艾宾浩斯复习中", systemImage: "brain.head.profile")
                            .font(.system(size: 11.5, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(WKTheme.amber.opacity(0.14))
                            .foregroundStyle(WKTheme.amber)
                            .clipShape(Capsule())
                    }
                    Text("\(store.practiceMode.subtitle)")
                        .font(.system(size: 12))
                        .foregroundStyle(WKTheme.muted(scheme))
                }
                Spacer()
                Text("本组 \(currentPos) / \(groupCount) 词 · 词表共 \(store.orderedWords.count) 词")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(WKTheme.muted(scheme))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(WKTheme.border(scheme))
                    Capsule()
                        .fill(WKTheme.accent(scheme))
                        .frame(width: max(6, geo.size.width * ratio))
                        .animation(.easeOut(duration: 0.22), value: ratio)
                }
            }
            .frame(height: 5)
        }
    }

    // MARK: - Main Word Typing Stage

    private func mainWordStage(word: WordItem) -> some View {
        let isSaved = store.isSavedInNotebook(word)

        return VStack(spacing: 16) {
            // Top badge row inside stage
            HStack {
                if let src = word.sourceTitle, !src.isEmpty {
                    Text(src)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(WKTheme.muted(scheme))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(WKTheme.subtleSurface(scheme))
                        .clipShape(Capsule())
                }
                if let syl = word.syllables, !syl.isEmpty, !store.practiceMode.hidesWord {
                    Text(syl)
                        .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(WKTheme.accent(scheme))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(WKTheme.accent(scheme).opacity(0.11))
                        .clipShape(Capsule())
                }
                Spacer()

                HStack(spacing: 8) {
                    if store.practiceMode.hidesWord && store.practiceMode != .exam {
                        Button {
                            store.revealSingleLetterHint()
                        } label: {
                            Label("提示 1 字母", systemImage: "lightbulb")
                                .font(.system(size: 11.5, weight: .semibold))
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    Button {
                        store.toggleSaveNotebook(word)
                    } label: {
                        Label(isSaved ? "已收藏" : "加入生词本", systemImage: isSaved ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(isSaved ? WKTheme.amber : WKTheme.ink(scheme))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button {
                        store.skipCurrentWord()
                    } label: {
                        Label("跳过", systemImage: "forward.end")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            // Large Character-by-Character Word Display
            wordCharactersView(word: word)
                .padding(.vertical, 10)
                .modifier(ShakeEffect(animatableData: CGFloat(store.errorShakeToken)))
                .animation(.easeInOut(duration: 0.22), value: store.errorShakeToken)

            // Phonetic & Pronunciation Row
            HStack(spacing: 12) {
                Button {
                    store.playCurrentWordAudio()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "speaker.wave.2.fill")
                            .foregroundStyle(WKTheme.accent(scheme))
                        let phon = word.phonetic(for: store.settings.accent)
                        if store.settings.showPhonetic && !phon.isEmpty && store.practiceMode != .dictation {
                            Text("\(store.settings.accent.shortLabel) \(phon)")
                                .font(.system(size: 13.5, weight: .medium, design: .monospaced))
                        } else {
                            Text("播放\(store.settings.accent.label)发音")
                                .font(.system(size: 13, weight: .medium))
                        }
                        Text("Tab")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(WKTheme.subtleSurface(scheme))
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(WKTheme.subtleSurface(scheme).opacity(0.65))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                // Accent quick switcher
                Button {
                    store.settings.accent = store.settings.accent == .us ? .uk : .us
                    store.playCurrentWordAudio()
                } label: {
                    Text(store.settings.accent == .us ? "切英音" : "切美音")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(WKTheme.muted(scheme))
                }
                .buttonStyle(.plain)
            }

            // Meaning Row
            if store.practiceMode == .dictation && !store.peekMeaningInDictation {
                Button {
                    store.peekMeaningInDictation = true
                } label: {
                    Label("听音拼写模式 · 点击偷看中文释义", systemImage: "eye")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(WKTheme.muted(scheme))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(WKTheme.subtleSurface(scheme))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            } else if store.settings.showMeaning || store.practiceMode == .recall || store.practiceMode == .exam || store.practiceMode == .context {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if !word.pos.isEmpty {
                        Text(word.pos)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(WKTheme.accent(scheme))
                    }
                    Text(word.meaning)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(WKTheme.ink(scheme))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 16)
            }

            // Context Cloze or Example Sentence
            if !word.sentence.isEmpty {
                VStack(spacing: 6) {
                    HStack(spacing: 8) {
                        let displayedSentence = (store.practiceMode == .context || store.practiceMode == .exam)
                            ? (MasteryEngine.buildContextCloze(word: word) ?? word.sentence)
                            : word.sentence

                        Text(displayedSentence)
                            .font(.system(size: 14))
                            .foregroundStyle(WKTheme.ink(scheme).opacity(0.88))
                            .multilineTextAlignment(.center)

                        if store.practiceMode != .exam {
                            Button {
                                SoundManager.shared.speakText(word.sentence, accent: store.settings.accent, rate: max(0.8, store.settings.audioRate * 0.95))
                            } label: {
                                Image(systemName: "play.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(WKTheme.accent(scheme))
                            }
                            .buttonStyle(.plain)
                            .help("朗读例句")
                        }
                    }

                    if let cn = word.sentenceTranslation, !cn.isEmpty {
                        Text(cn)
                            .font(.system(size: 12.5))
                            .foregroundStyle(WKTheme.muted(scheme))
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(WKTheme.subtleSurface(scheme).opacity(0.75))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            // Optional AI Context Note / Enrich Button
            if let note = word.aiContextNote, !note.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(WKTheme.accent(scheme))
                    Text(note)
                        .font(.system(size: 12.5))
                        .foregroundStyle(WKTheme.ink(scheme))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(WKTheme.accent(scheme).opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            } else if store.settings.byokAi.enabled && !store.settings.byokAi.apiKey.isEmpty {
                HStack(spacing: 8) {
                    Button {
                        isLoadingAI = true
                        aiErrorMessage = ""
                        Task {
                            do {
                                try await store.enrichCurrentWordWithAI()
                            } catch {
                                aiErrorMessage = error.localizedDescription
                            }
                            isLoadingAI = false
                        }
                    } label: {
                        HStack(spacing: 5) {
                            if isLoadingAI {
                                ProgressView().controlSize(.small)
                            } else {
                                Image(systemName: "sparkles")
                            }
                            Text("AI 语境释义补全")
                                .font(.system(size: 12, weight: .medium))
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(isLoadingAI)

                    if !aiErrorMessage.isEmpty {
                        Text(aiErrorMessage)
                            .font(.system(size: 11.5))
                            .foregroundStyle(WKTheme.crimson)
                    }
                }
            }
        }
        .wkCard(padding: 24, cornerRadius: 18)
    }

    private func wordCharactersView(word: WordItem) -> some View {
        let chars = Array(word.word)
        let fontSize: CGFloat = chars.count > 16 ? 34 : (chars.count > 12 ? 44 : 54)

        return HStack(spacing: 3) {
            ForEach(Array(chars.enumerated()), id: \.offset) { idx, ch in
                let isTyped = idx < store.typedLength
                let isCurrent = idx == store.typedLength
                let isRevealedHint = store.revealedHintIdx == idx
                let shouldMask = store.practiceMode.hidesWord && !isTyped && !isRevealedHint && ch != " " && ch != "-" && ch != "'"

                VStack(spacing: 5) {
                    Text(shouldMask ? "•" : (ch == " " ? "␣" : String(ch)))
                        .font(WKTheme.wordFont(store.settings.wordFont, size: fontSize))
                        .foregroundStyle(
                            isTyped
                                ? WKTheme.accent(scheme)
                                : (isCurrent
                                    ? (store.hasErrorFlash ? WKTheme.crimson : WKTheme.activeBlue)
                                    : (isRevealedHint ? WKTheme.amber : WKTheme.muted(scheme).opacity(0.45)))
                        )
                        .frame(minWidth: ch == " " ? 22 : nil)

                    Capsule()
                        .fill(
                            isCurrent
                                ? (store.hasErrorFlash ? WKTheme.crimson : WKTheme.activeBlue)
                                : (isTyped ? WKTheme.accent(scheme).opacity(0.35) : Color.clear)
                        )
                        .frame(width: ch == " " ? 20 : max(14, fontSize * 0.55), height: 3.5)
                }
            }
        }
        .contentShape(Rectangle())
    }

    // MARK: - Synchronized Passage Card

    private func passageCard(word: WordItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showPassage.toggle()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "book.pages.fill")
                            .foregroundStyle(WKTheme.accent(scheme))
                        Text("同步语境短文：\(word.passageTitle ?? "主题阅读")")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(WKTheme.ink(scheme))
                        Image(systemName: showPassage ? "chevron.up" : "chevron.down")
                            .font(.system(size: 11))
                            .foregroundStyle(WKTheme.muted(scheme))
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                if showPassage {
                    Button {
                        showPassageCn.toggle()
                    } label: {
                        Text(showPassageCn ? "隐藏译文" : "显示译文")
                            .font(.system(size: 11.5, weight: .medium))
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
                        Label(isSpeakingPassage ? "停止朗读" : "朗读短文", systemImage: isSpeakingPassage ? "stop.fill" : "speaker.wave.2")
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            if showPassage, let text = word.passage {
                Text(highlightedPassage(text: text, target: word.word))
                    .font(.system(size: 14.5))
                    .lineSpacing(6)
                    .foregroundStyle(WKTheme.ink(scheme))
                    .textSelection(.enabled)

                if showPassageCn, let cn = word.passageTranslation, !cn.isEmpty {
                    Text(cn)
                        .font(.system(size: 13))
                        .lineSpacing(5)
                        .foregroundStyle(WKTheme.muted(scheme))
                        .padding(.top, 4)
                }
            }
        }
        .wkCard(padding: 16, cornerRadius: 14)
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
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
        for m in matches {
            if let range = Range(m.range, in: text), let attrRange = Range(range, in: attr) {
                attr[attrRange].foregroundColor = WKTheme.accent(scheme)
                attr[attrRange].font = .system(size: 14.5, weight: .bold)
                attr[attrRange].underlineStyle = .single
            }
        }
        return attr
    }

    // MARK: - Session Metrics Footer

    private var sessionFooterStrip: some View {
        HStack(spacing: 16) {
            metricPill(icon: "speedometer", label: "速度", value: "\(store.stats.wpm) WPM")
            metricPill(icon: "target", label: "正确率", value: "\(store.stats.accuracy)%")
            metricPill(icon: "flame.fill", label: "连击", value: "\(store.stats.streak)", tint: WKTheme.amber)
            metricPill(icon: "checkmark.circle.fill", label: "今日完成", value: "\(store.todayPracticedCount) 词", tint: WKTheme.accent(scheme))
            Spacer()
            Text("直接敲击键盘即可拼写 · Tab 听音 · Esc 重写 · Backspace 退格")
                .font(.system(size: 11.5))
                .foregroundStyle(WKTheme.muted(scheme))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(WKTheme.surface(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(WKTheme.border(scheme), lineWidth: 1)
        )
    }

    private func metricPill(icon: String, label: String, value: String, tint: Color? = nil) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(tint ?? WKTheme.muted(scheme))
            Text(label)
                .font(.system(size: 11.5))
                .foregroundStyle(WKTheme.muted(scheme))
            Text(value)
                .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                .foregroundStyle(WKTheme.ink(scheme))
        }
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
