#if os(macOS)
import SwiftUI
import AppKit

/// Concept Board Screen 06: MenuBarExtra 1-Min Micro Burst Popover
struct MenuBarBurstView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) private var scheme

    @State private var burstWords: [WordItem] = []
    @State private var burstIndex: Int = 0
    @State private var typedText: String = ""
    @State private var secondsRemaining: Int = 60
    @State private var isTimerRunning: Bool = false
    @State private var completedCount: Int = 0
    @State private var burstFinished: Bool = false
    @FocusState private var isInputFocused: Bool

    private var activeWord: WordItem? {
        guard !burstWords.isEmpty, burstIndex < burstWords.count else { return nil }
        return burstWords[burstIndex]
    }

    var body: some View {
        VStack(spacing: 14) {
            // Top bar: Micro Burst indicator + 1:00 timer
            HStack {
                Label("1 分钟微练习", systemImage: "bolt.fill")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(WKTheme.accent(scheme))

                Spacer()

                Text(formattedTime)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(secondsRemaining <= 10 ? WKTheme.crimson : WKTheme.muted(scheme))
            }

            if burstFinished {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(WKTheme.accent(scheme))
                    Text("微练习完成！已拼 \(completedCount) 词")
                        .font(.system(size: 14, weight: .bold))
                    Button("再来 1 组 (5 词)") {
                        startNewBurst()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(WKTheme.emerald)
                    .controlSize(.small)
                }
                .frame(height: 108)
            } else if let word = activeWord {
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        highlightedWord(word.word)
                        Button {
                            SoundManager.shared.speakWord(word.word, accent: store.settings.accent, rate: store.settings.audioRate)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(WKTheme.muted(scheme))
                        }
                        .buttonStyle(.plain)
                    }

                    Text([word.pos, word.meaning].filter { !$0.isEmpty }.joined(separator: " "))
                        .font(.system(size: 12))
                        .foregroundStyle(WKTheme.muted(scheme))
                        .lineLimit(1)

                    // Compact native typing field inside popover
                    TextField("在此直接输入拼写...", text: $typedText)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 13, design: .monospaced))
                        .multilineTextAlignment(.center)
                        .focused($isInputFocused)
                        .onChange(of: typedText) { _, newValue in
                            handleBurstInput(newValue, target: word)
                        }

                    // 5-dot micro burst progress
                    HStack(spacing: 6) {
                        ForEach(0..<max(1, burstWords.count), id: \.self) { idx in
                            Circle()
                                .fill(
                                    idx < burstIndex
                                        ? WKTheme.accent(scheme)
                                        : (idx == burstIndex ? WKTheme.accent(scheme).opacity(0.6) : WKTheme.border(scheme))
                                )
                                .frame(width: idx == burstIndex ? 7 : 5.5, height: idx == burstIndex ? 7 : 5.5)
                        }
                    }
                }
            }

            Divider().overlay(WKTheme.border(scheme))

            // Quick Native Actions
            HStack(spacing: 8) {
                Button("打开主窗口") {
                    openMainWindow()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                if !store.dueWords.isEmpty {
                    Button("复习 (\(store.dueWords.count))") {
                        openMainWindow()
                        store.startEbbinghausReview()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(WKTheme.emerald)
                    .controlSize(.small)
                }

                Spacer()

                Button {
                    startNewBurst()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.plain)
                .foregroundStyle(WKTheme.muted(scheme))
                .help("换一组 5 词")

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "power")
                }
                .buttonStyle(.plain)
                .foregroundStyle(WKTheme.muted(scheme))
                .help("退出 Fountype 思涌")
            }
        }
        .padding(16)
        .frame(width: 300)
        .background(WKTheme.canvas(scheme))
        .onAppear {
            NSApp.activate(ignoringOtherApps: true)
            if burstWords.isEmpty { startNewBurst() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                isInputFocused = true
            }
        }
        .task(id: isTimerRunning) {
            guard isTimerRunning && !burstFinished else { return }
            while !Task.isCancelled && isTimerRunning && !burstFinished {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled && isTimerRunning && !burstFinished else { break }
                if secondsRemaining > 0 {
                    secondsRemaining -= 1
                } else {
                    burstFinished = true
                    isTimerRunning = false
                }
            }
        }
    }

    private var formattedTime: String {
        let m = secondsRemaining / 60
        let s = secondsRemaining % 60
        return String(format: "%d:%02d", m, s)
    }

    private func highlightedWord(_ target: String) -> some View {
        let tChars = Array(target)
        let inChars = Array(typedText.lowercased())
        var matched = 0
        for i in 0..<min(tChars.count, inChars.count) {
            if String(tChars[i]).lowercased() == String(inChars[i]) {
                matched += 1
            } else {
                break
            }
        }

        return HStack(spacing: 1) {
            ForEach(Array(tChars.enumerated()), id: \.offset) { idx, ch in
                Text(String(ch))
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(idx < matched ? WKTheme.accent(scheme) : WKTheme.muted(scheme).opacity(0.65))
            }
        }
    }

    private func handleBurstInput(_ newValue: String, target: WordItem) {
        if !newValue.isEmpty && !isTimerRunning {
            isTimerRunning = true
        }
        let lowerIn = newValue.lowercased()
        let lowerTarget = target.word.lowercased()
        if lowerTarget.hasPrefix(lowerIn) {
            if store.settings.keySound && !newValue.isEmpty {
                SoundManager.shared.playKeyClick(profile: store.settings.keySoundProfile, isBigKey: false)
            }
            if lowerIn == lowerTarget {
                if store.settings.keySound { SoundManager.shared.playSuccessChime() }
                completedCount += 1
                store.totalPracticed += 1
                store.persistState()
                typedText = ""
                if burstIndex + 1 < burstWords.count {
                    burstIndex += 1
                    if let next = activeWord, store.settings.autoPlayAudio {
                        SoundManager.shared.speakWord(next.word, accent: store.settings.accent, rate: store.settings.audioRate)
                    }
                } else {
                    burstFinished = true
                    isTimerRunning = false
                }
            }
        } else {
            if store.settings.keySound { SoundManager.shared.playErrorBeep() }
            // Keep only matching prefix so burst typing stays crisp
            typedText = String(newValue.dropLast())
        }
    }

    private func startNewBurst() {
        let pool: [WordItem] = !store.dueWords.isEmpty
            ? store.dueWords.map { $0.toWordItem() }
            : store.orderedWords
        let picked = Array(pool.shuffled().prefix(5))
        burstWords = picked.isEmpty ? Array(OfficialCatalog.starterWords.prefix(5)) : picked
        burstIndex = 0
        typedText = ""
        secondsRemaining = 60
        completedCount = 0
        burstFinished = false
        isTimerRunning = false
        isInputFocused = true
    }

    private func openMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        for w in NSApp.windows where w.canBecomeMain {
            w.makeKeyAndOrderFront(nil)
            return
        }
    }
}
#endif
