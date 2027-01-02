import SwiftUI
import AppKit

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var testingByok = false
    @State private var byokTestFeedback: (ok: Bool, text: String)? = nil

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Fountype · 思涌 偏好设置")
                        .font(.system(size: 16, weight: .bold))
                    Text("所有设置与学习数据均保存在本地 Mac，无需账号登录")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("完成") {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(16)

            Divider()

            Form {
                Section("发音与机械轴音效") {
                    Picker("口音偏好", selection: $store.settings.accent) {
                        ForEach(AccentType.allCases) { acc in
                            Text(acc.label).tag(acc)
                        }
                    }

                    Toggle("切词自动播放发音", isOn: $store.settings.autoPlayAudio)
                    Toggle("优先使用在线真人词典语音（离线自动切 macOS 系统语音）", isOn: $store.settings.useOnlineVoice)

                    HStack {
                        Text("离线系统语音")
                        Spacer()
                        Text(SoundManager.activeOfflineVoiceLabel(for: store.settings.accent))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("语速：\(String(format: "%.2fx", store.settings.audioRate))")
                        Slider(value: $store.settings.audioRate, in: 0.7...1.3, step: 0.05)
                    }

                    Picker("单次朗读次数", selection: $store.settings.audioRepeat) {
                        Text("1 遍").tag(1)
                        Text("2 遍").tag(2)
                    }

                    Toggle("启用真实机械键盘轴体音效", isOn: $store.settings.keySound)

                    if store.settings.keySound {
                        Picker("轴体音色", selection: $store.settings.keySoundProfile) {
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
                    Picker("工作区模式", selection: $store.settings.workspaceProfile) {
                        ForEach(WorkspaceProfile.allCases) { p in
                            Text("\(p.title) · \(p.subtitle)").tag(p)
                        }
                    }

                    HStack {
                        Text("模式选择引导页")
                        Spacer()
                        Button("重新预览双模式选择") {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                store.isOnboardingPresented = true
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    Picker("外观主题", selection: $store.settings.theme) {
                        ForEach(AppThemePreference.allCases) { theme in
                            Text(theme.label).tag(theme)
                        }
                    }

                    Picker("单词字体风格", selection: $store.settings.wordFont) {
                        ForEach(WordFontStyle.allCases) { font in
                            Text(font.label).tag(font)
                        }
                    }

                    Picker("词表排序方式", selection: $store.settings.wordOrder) {
                        ForEach(WordOrderMode.allCases) { order in
                            Text(order.label).tag(order)
                        }
                    }

                    Stepper("每组任务词数：\(store.settings.taskSize) 词", value: $store.settings.taskSize, in: 5...50, step: 1)

                    Toggle("显示十指盲打指法键盘", isOn: $store.settings.fingerHints)
                    Toggle("显示中文释义", isOn: $store.settings.showMeaning)
                    Toggle("显示音标", isOn: $store.settings.showPhonetic)
                }

                Section("可选 BYOK AI 语境释义（自带密钥直连）") {
                    Picker("服务商", selection: Binding(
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
                        TextField("API Base URL", text: $store.settings.byokAi.baseUrl)
                        TextField("模型名称", text: $store.settings.byokAi.model)
                        SecureField("API Key（仅存本机，导出备份时自动脱敏）", text: $store.settings.byokAi.apiKey)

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
                        Button("在 Finder 中打开") {
                            NSWorkspace.shared.open(PersistenceStore.shared.appSupportDirectory)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    HStack {
                        Text("生词本 \(store.notebook.count) 词 · 今日待复习 \(store.dueWords.count) 词 · 连续打卡 \(store.streakSummary.currentStreak) 天")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("备份与恢复") {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                store.isBackupPresented = true
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }
            .formStyle(.grouped)
        }
        .frame(width: 600, height: 640)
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
