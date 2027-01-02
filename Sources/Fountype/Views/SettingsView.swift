import SwiftUI
#if os(macOS)
import AppKit
#endif

struct SettingsView: View {
    @Environment(AppStore.self) private var store

    @State private var testingByok = false
    @State private var byokTestFeedback: (ok: Bool, text: String)? = nil
    @State private var showParentalGate = false
    @State private var gateA = 7
    @State private var gateB = 8
    @State private var gateAnswer = ""
    @State private var gateError = ""

    var body: some View {
        @Bindable var bindableStore = store

        Form {
            Section("发音与机械轴音效") {
                Picker("口音偏好", selection: $bindableStore.settings.accent) {
                    ForEach(AccentType.allCases) { acc in
                        Text(acc.label).tag(acc)
                    }
                }

                Toggle("切词自动播放离线语音", isOn: $bindableStore.settings.autoPlayAudio)

                HStack {
                    Text("系统离线发音引擎")
                    Spacer()
                    Text(SoundManager.activeOfflineVoiceLabel(for: store.settings.accent))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("语速：\(String(format: "%.2fx", store.settings.audioRate))")
                    Slider(value: $bindableStore.settings.audioRate, in: 0.7...1.3, step: 0.05)
                }

                Picker("单次朗读次数", selection: $bindableStore.settings.audioRepeat) {
                    Text("1 遍").tag(1)
                    Text("2 遍").tag(2)
                }

                Toggle("启用原创合成机械轴体音效", isOn: $bindableStore.settings.keySound)

                if store.settings.keySound {
                    Picker("轴体音色", selection: $bindableStore.settings.keySoundProfile) {
                        ForEach(KeySoundProfile.allCases) { profile in
                            Text("\(profile.label) · \(profile.subtitle)").tag(profile)
                        }
                    }

                    HStack {
                        Text("试听当前机械轴")
                        Spacer()
                        Button("试敲 3 下") {
                            let profile = store.settings.keySoundProfile
                            SoundManager.shared.playKeyClick(profile: profile, isBigKey: false)
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                                SoundManager.shared.playKeyClick(profile: profile, isBigKey: false)
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                                SoundManager.shared.playKeyClick(profile: profile, isBigKey: true)
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }

            Section("练习界面与双工作区模式") {
                Picker("工作区模式", selection: $bindableStore.settings.workspaceProfile) {
                    ForEach(WorkspaceProfile.allCases) { p in
                        Text("\(p.title) · \(p.subtitle)").tag(p)
                    }
                }

                HStack {
                    Text("模式对比视图")
                    Spacer()
                    Button("打开双模式对比页") {
                        store.isOnboardingPresented = true
                        #if os(macOS)
                        for w in NSApp.windows where w.canBecomeMain {
                            w.makeKeyAndOrderFront(nil)
                            break
                        }
                        #else
                        store.isSettingsPresented = false
                        #endif
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Picker("外观主题", selection: $bindableStore.settings.theme) {
                    ForEach(AppThemePreference.allCases) { theme in
                        Text(theme.label).tag(theme)
                    }
                }

                Picker("单词字体风格", selection: $bindableStore.settings.wordFont) {
                    ForEach(WordFontStyle.allCases) { font in
                        Text(font.label).tag(font)
                    }
                }

                Picker("词表排序方式", selection: $bindableStore.settings.wordOrder) {
                    ForEach(WordOrderMode.allCases) { order in
                        Text(order.label).tag(order)
                    }
                }

                Stepper("每组任务词数：\(store.settings.taskSize) 词", value: $bindableStore.settings.taskSize, in: 5...50, step: 1)

                Toggle("显示十指盲打指法键盘", isOn: $bindableStore.settings.fingerHints)
                Toggle("显示中文释义", isOn: $bindableStore.settings.showMeaning)
                Toggle("显示音标", isOn: $bindableStore.settings.showPhonetic)
            }

            Section("Apple 端侧智能与可选 BYOK 语境释义") {
                let onDeviceStatus = OnDeviceIntelligence.shared.currentStatus()
                Toggle("优先使用 Apple 端侧模型 (FoundationModels)", isOn: $bindableStore.settings.useOnDeviceAI)

                HStack(spacing: 6) {
                    Circle()
                        .fill(onDeviceStatus.isAvailable ? WKTheme.emerald : WKTheme.amber)
                        .frame(width: 7, height: 7)
                    Text(onDeviceStatus.label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if store.isGuidedProfile {
                    Toggle("家长许可：允许引导学习（学生模式）使用外部 BYOK 模型", isOn: Binding(
                        get: { store.settings.allowExternalAIInGuidedMode },
                        set: { next in
                            if next && !store.settings.allowExternalAIInGuidedMode {
                                gateA = Int.random(in: 6...9)
                                gateB = Int.random(in: 7...9)
                                gateAnswer = ""
                                gateError = ""
                                showParentalGate = true
                            } else {
                                store.settings.allowExternalAIInGuidedMode = false
                            }
                        }
                    ))
                }

                if !store.isGuidedProfile || store.settings.allowExternalAIInGuidedMode {
                    Picker("外部 BYOK 服务商（降级备选）", selection: Binding(
                        get: { store.settings.byokAi.provider },
                        set: { next in
                            store.settings.byokAi.provider = next
                            store.settings.byokAi.enabled = next != .none
                            if !next.defaultBaseUrl.isEmpty {
                                store.settings.byokAi.baseUrl = next.defaultBaseUrl
                            }
                            if !next.defaultModel.isEmpty {
                                store.settings.byokAi.model = next.defaultModel
                            }
                            byokTestFeedback = nil
                        }
                    )) {
                        ForEach(AIProviderType.allCases) { p in
                            Text(p.label).tag(p)
                        }
                    }

                    if store.settings.byokAi.provider != .none {
                        TextField("API Base URL", text: $bindableStore.settings.byokAi.baseUrl)
                        TextField("模型名称", text: $bindableStore.settings.byokAi.model)
                        SecureField("API Key（仅存本机，导出备份时自动脱敏）", text: $bindableStore.settings.byokAi.apiKey)

                        HStack {
                            Button {
                                runByokTest()
                            } label: {
                                HStack(spacing: 6) {
                                    if testingByok { ProgressView().controlSize(.small) }
                                    Text("测试连接")
                                }
                            }
                            .buttonStyle(.bordered)
                            .disabled(testingByok || store.settings.byokAi.apiKey.trimmingCharacters(in: .whitespaces).isEmpty)

                            if let fb = byokTestFeedback {
                                Text(fb.text)
                                    .font(.caption)
                                    .foregroundStyle(fb.ok ? WKTheme.emerald : WKTheme.crimson)
                                    .lineLimit(2)
                            }
                        }
                    }
                } else {
                    Text("儿童/学生隐私保护已开启：当前模式仅使用离线词库与 Apple 端侧模型，不会向第三方 AI 服务发送任何数据。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("本地数据存储与隐私") {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("本地数据目录")
                        Text(PersistenceStore.shared.appSupportDirectory.path)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                    Spacer()
                    #if os(macOS)
                    Button("在 Finder 中打开") {
                        NSWorkspace.shared.open(PersistenceStore.shared.appSupportDirectory)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    #endif
                }

                HStack {
                    Text("生词本 \(store.notebook.count) 词 · 今日待复习 \(store.dueWords.count) 词 · 连续打卡 \(store.streakSummary.currentStreak) 天")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("重建 Spotlight 索引") {
                        SpotlightIndexer.shared.reindexAll(store.notebook)
                        store.showToast("已将 \(store.notebook.count) 条生词同步至 Spotlight 索引")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button("备份与恢复") {
                        store.isBackupPresented = true
                        #if os(macOS)
                        for w in NSApp.windows where w.canBecomeMain {
                            w.makeKeyAndOrderFront(nil)
                            break
                        }
                        #else
                        store.isSettingsPresented = false
                        #endif
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .formStyle(.grouped)
        #if os(macOS)
        .frame(width: 580, height: 600)
        #endif
        .alert("家长验证 · Parental Gate", isPresented: $showParentalGate) {
            TextField("请输入计算结果", text: $gateAnswer)
            Button("取消", role: .cancel) {}
            Button("确认解锁") {
                if Int(gateAnswer.trimmingCharacters(in: .whitespaces)) == gateA * gateB {
                    store.settings.allowExternalAIInGuidedMode = true
                } else {
                    store.showToast("家长验证未通过，保持儿童隐私保护开启")
                }
            }
        } message: {
            Text("开启引导模式外部 AI 连接前，请由家长计算：\(gateA) × \(gateB) = ?")
        }
    }

    private func runByokTest() {
        testingByok = true
        byokTestFeedback = nil
        var cfg = store.settings.byokAi
        cfg.enabled = true
        Task {
            do {
                let res = try await DictionaryEngine.shared.fetchByokContextDefinition(
                    word: "resilient",
                    sentence: "Designing resilient native macOS applications.",
                    config: cfg
                )
                byokTestFeedback = (true, "连接成功：\(res.meaning) · \(res.contextNote)")
            } catch {
                byokTestFeedback = (false, error.localizedDescription)
            }
            testingByok = false
        }
    }
}
