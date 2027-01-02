import SwiftUI

struct PaletteAction: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let shortcut: String?
    let keywords: String
    let perform: () -> Void
}

struct CommandPaletteOverlay: View {
    @Environment(AppStore.self) private var store
    #if os(macOS)
    @Environment(\.openSettings) private var openSettings
    #endif
    @State private var query: String = ""
    @State private var selectedIndex: Int = 0
    @FocusState private var isSearchFocused: Bool

    private var allActions: [PaletteAction] {
        var list: [PaletteAction] = [
            PaletteAction(
                id: "mode-cycle",
                title: "切换练习模式",
                subtitle: "当前：\(store.practiceMode.label)（跟打 / 默写 / 听写 / 语境 / 测验）",
                icon: "slider.horizontal.3",
                shortcut: "⇧⌘M",
                keywords: "mode practice copy recall dictation context exam 模式 默写 听写"
            ) { store.cyclePracticeMode() },
            PaletteAction(
                id: "profile-toggle",
                title: store.isGuidedProfile ? "切换至「专注盲打」模式" : "切换至「引导学习」模式",
                subtitle: store.isGuidedProfile ? "成人极简画布 · 单色键帽 · 零干扰" : "学生模式 · 马卡龙十指键盘 · 星标打卡",
                icon: store.isGuidedProfile ? "keyboard" : "book.pages",
                shortcut: nil,
                keywords: "profile focus guided adult student 双模式 切换"
            ) {
                store.selectWorkspaceProfile(store.isGuidedProfile ? .focus : .guided)
            },
            PaletteAction(
                id: "ebbinghaus-review",
                title: "开始今日艾宾浩斯复习",
                subtitle: "今日到期 \(store.dueWords.count) 词 · 按遗忘曲线优先级排序",
                icon: "brain.head.profile",
                shortcut: "⇧⌘R",
                keywords: "review ebbinghaus due 复习 艾宾浩斯"
            ) { store.startEbbinghausReview() },
            PaletteAction(
                id: "toggle-sound",
                title: store.settings.keySound ? "关闭机械轴按键音效" : "开启机械轴按键音效",
                subtitle: "当前轴体：\(store.settings.keySoundProfile.label)",
                icon: store.settings.keySound ? "speaker.slash" : "speaker.wave.2",
                shortcut: nil,
                keywords: "sound audio key mechanical switch 音效 声音 机械轴"
            ) {
                store.settings.keySound.toggle()
                store.showToast(store.settings.keySound ? "已开启机械轴音效" : "已静音机械轴音效")
            },
            PaletteAction(
                id: "toggle-theme",
                title: "切换暖纸浅色 / 深墨暗色主题",
                subtitle: "当前：\(store.settings.theme.label)",
                icon: store.settings.theme == .dark ? "sun.max" : "moon.stars",
                shortcut: "⇧⌘L",
                keywords: "theme dark light ink paper 主题 深色 浅色"
            ) { store.toggleTheme() },
            PaletteAction(
                id: "open-worksheet",
                title: "打开 A4 纸质默写单预览与打印",
                subtitle: "支持栏数、音标、书写线与词库提示区实时配置",
                icon: "printer",
                shortcut: "⌘P",
                keywords: "print pdf worksheet a4 打印 默写单"
            ) { store.isWorksheetPresented = true },
            PaletteAction(
                id: "nav-library",
                title: "前往词库与生词本",
                subtitle: "浏览 \(OfficialCatalog.dictionaries.count) 套内置离线词库与 6 阶艾宾浩斯生词表",
                icon: "books.vertical",
                shortcut: "⌘2",
                keywords: "library decks notebook 词库 生词本"
            ) { store.activeSection = .library },
            PaletteAction(
                id: "nav-extractor",
                title: "前往文章提词器",
                subtitle: "从外刊或粘贴文本中一键提取核心生词",
                icon: "doc.text.magnifyingglass",
                shortcut: "⌘3",
                keywords: "extract article text 文章 提词"
            ) { store.activeSection = .extractor },
            PaletteAction(
                id: "nav-report",
                title: "前往掌握度分析与家长战报",
                subtitle: "查看 14 天趋势、7 天延迟留存与 PNG 战报",
                icon: "chart.xyaxis.line",
                shortcut: "⌘4",
                keywords: "report analytics retention 战报 分析"
            ) { store.activeSection = .report },
            PaletteAction(
                id: "open-backup",
                title: "数据备份与恢复",
                subtitle: "导出/导入 Fountype / WordKey JSON 备份文件",
                icon: "externaldrive.badge.timemachine",
                shortcut: "⌘B",
                keywords: "backup restore json 备份 恢复"
            ) { store.isBackupPresented = true },
            PaletteAction(
                id: "open-settings",
                title: "打开偏好设置",
                subtitle: "口音、轴体、字体、BYOK AI 与本地数据目录",
                icon: "gearshape",
                shortcut: "⌘,",
                keywords: "settings preferences 设置 偏好"
            ) {
                #if os(macOS)
                openSettings()
                #else
                store.isSettingsPresented = true
                #endif
            },
        ]

        // Quick deck switching directly inside Command Palette
        for dict in OfficialCatalog.dictionaries {
            list.append(PaletteAction(
                id: "deck-\(dict.id)",
                title: "切换词库：\(dict.shortTitle)",
                subtitle: "\(dict.category) · 约 \(dict.wordCountApprox) 词",
                icon: "book.closed",
                shortcut: nil,
                keywords: "deck dict switch \(dict.id) \(dict.shortTitle) \(dict.category) 词库"
            ) {
                Task { await store.loadDictionary(dictId: dict.id, switchToPractice: true) }
            })
        }
        return list
    }

    private var filteredActions: [PaletteAction] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return Array(allActions.prefix(10)) }
        return allActions.filter {
            $0.title.lowercased().contains(q) ||
            $0.subtitle.lowercased().contains(q) ||
            $0.keywords.lowercased().contains(q)
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture { close() }

            VStack(spacing: 0) {
                // Search Header
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.6))

                    TextField("搜索命令、词库或快捷操作...", text: $query)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .focused($isSearchFocused)
                        .onSubmit {
                            runSelected()
                        }

                    Text("⌘K")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.1))
                        .foregroundStyle(Color.white.opacity(0.65))
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)

                Divider().overlay(Color.white.opacity(0.1))

                // Results List
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            if filteredActions.isEmpty {
                                Text("未找到匹配的命令或词库")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.white.opacity(0.5))
                                    .padding(.vertical, 28)
                            } else {
                                ForEach(Array(filteredActions.enumerated()), id: \.element.id) { idx, item in
                                    let isSelected = idx == min(selectedIndex, max(0, filteredActions.count - 1))
                                    Button {
                                        selectedIndex = idx
                                        runSelected()
                                    } label: {
                                        HStack(spacing: 12) {
                                            Image(systemName: item.icon)
                                                .font(.system(size: 14, weight: .medium))
                                                .frame(width: 24)
                                                .foregroundStyle(isSelected ? .white : WKTheme.emeraldDark)

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(item.title)
                                                    .font(.system(size: 13.5, weight: .semibold))
                                                    .foregroundStyle(.white)
                                                Text(item.subtitle)
                                                    .font(.system(size: 11.5))
                                                    .foregroundStyle(isSelected ? Color.white.opacity(0.85) : Color.white.opacity(0.55))
                                                    .lineLimit(1)
                                            }

                                            Spacer()

                                            if let sc = item.shortcut {
                                                Text(sc)
                                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2.5)
                                                    .background(isSelected ? Color.white.opacity(0.2) : Color.white.opacity(0.08))
                                                    .foregroundStyle(.white.opacity(0.9))
                                                    .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                                            }
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 9)
                                        .background(isSelected ? WKTheme.emerald : Color.clear)
                                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                    .id(item.id)
                                    .onHover { hovering in
                                        if hovering { selectedIndex = idx }
                                    }
                                }
                            }
                        }
                        .padding(10)
                    }
                    .frame(maxHeight: 330)
                    .onChange(of: selectedIndex) { _, next in
                        if next < filteredActions.count {
                            proxy.scrollTo(filteredActions[next].id, anchor: .center)
                        }
                    }
                }

                Divider().overlay(Color.white.opacity(0.1))

                HStack(spacing: 14) {
                    Text("↑↓ 移动选择")
                    Text("↵ 执行命令")
                    Text("Esc 关闭")
                    Spacer()
                    Text("Fountype · 思涌 Command Palette")
                }
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.45))
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
            }
            .frame(width: 560)
            .background(Color(red: 0.09, green: 0.11, blue: 0.13).opacity(0.96))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.45), radius: 32, y: 14)
            .onKeyPress(.upArrow) {
                if selectedIndex > 0 { selectedIndex -= 1 }
                return .handled
            }
            .onKeyPress(.downArrow) {
                if selectedIndex + 1 < filteredActions.count { selectedIndex += 1 }
                return .handled
            }
            .onKeyPress(.escape) {
                close()
                return .handled
            }
        }
        .onAppear {
            selectedIndex = 0
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                isSearchFocused = true
            }
        }
        .onChange(of: query) { _, _ in
            selectedIndex = 0
        }
    }

    private func runSelected() {
        let items = filteredActions
        guard !items.isEmpty else { return }
        let safeIdx = max(0, min(selectedIndex, items.count - 1))
        let action = items[safeIdx]
        close()
        DispatchQueue.main.async {
            action.perform()
        }
    }

    private func close() {
        store.isCommandPalettePresented = false
    }
}
