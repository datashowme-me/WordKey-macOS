import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.colorScheme) private var scheme

    @State private var selectedTab: LibraryTab = .dictionaries
    @State private var selectedCategory: String = "全部"
    @State private var searchText: String = ""
    @State private var notebookFilter: NotebookFilter = .all
    @State private var editingTagWordId: String? = nil
    @State private var newTagInput: String = ""

    enum LibraryTab: String, CaseIterable {
        case dictionaries = "15 套离线词库"
        case notebook = "个人生词本"
    }

    enum NotebookFilter: String, CaseIterable {
        case all = "全部"
        case due = "今日到期"
        case unmastered = "未掌握"
        case verified = "真掌握认证"
        case favorites = "已收藏"
    }

    private var categories: [String] {
        var seen: [String] = ["全部"]
        for d in OfficialCatalog.dictionaries {
            if !seen.contains(d.category) { seen.append(d.category) }
        }
        return seen
    }

    private var filteredDictionaries: [DictionaryMeta] {
        OfficialCatalog.dictionaries.filter { d in
            let catOk = selectedCategory == "全部" || d.category == selectedCategory
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let searchOk = q.isEmpty ||
                d.title.lowercased().contains(q) ||
                d.shortTitle.lowercased().contains(q) ||
                d.category.lowercased().contains(q) ||
                d.description.lowercased().contains(q)
            return catOk && searchOk
        }
    }

    private var filteredNotebook: [NotebookWordItem] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.notebook.filter { item in
            let filterOk: Bool
            switch notebookFilter {
            case .all: filterOk = true
            case .due: filterOk = RetentionEngine.isWordDueToday(item)
            case .unmastered: filterOk = !item.isMastered
            case .verified: filterOk = item.verifiedMastered
            case .favorites: filterOk = item.isFavorite
            }
            guard filterOk else { return false }
            guard !q.isEmpty else { return true }
            return item.word.lowercased().contains(q)
                || item.lemma.lowercased().contains(q)
                || item.meaning.lowercased().contains(q)
                || item.tags.contains(where: { $0.lowercased().contains(q) })
        }
    }

    var body: some View {
        ZStack {
            WKTheme.canvas(scheme).ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar
                Divider().overlay(WKTheme.border(scheme))

                if selectedTab == .dictionaries {
                    dictionariesContent
                } else {
                    notebookContent
                }
            }
        }
    }

    private var headerBar: some View {
        HStack(spacing: 14) {
            Picker("", selection: $selectedTab) {
                ForEach(LibraryTab.allCases, id: \.self) { tab in
                    Text(tab == .notebook ? "\(tab.rawValue) (\(store.notebook.count))" : tab.rawValue)
                        .tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 280)

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(WKTheme.muted(scheme))
                TextField(selectedTab == .dictionaries ? "搜索词库名称、年级、考试..." : "搜索单词、词根、释义或标签...", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(WKTheme.muted(scheme))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(WKTheme.surface(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(WKTheme.border(scheme), lineWidth: 1)
            )
            .frame(maxWidth: 320)

            Spacer()

            if selectedTab == .notebook {
                HStack(spacing: 8) {
                    Button {
                        store.startEbbinghausReview()
                    } label: {
                        Label("今日艾宾浩斯复习 (\(store.dueWords.count))", systemImage: "brain.head.profile")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(WKTheme.emerald)
                    .controlSize(.small)

                    Menu {
                        Button("导出 Anki 卡片 (.tsv)") {
                            exportAnki()
                        }
                        Button("导出 Excel 表格 (.csv)") {
                            exportCSV()
                        }
                        Divider()
                        Button("全量无提示独立测试") {
                            let words = filteredNotebook.map { $0.toWordItem() }
                            store.startIndependentExam(targetWords: words, title: "生词本独立测试 (\(words.count) 词)")
                        }
                        .disabled(filteredNotebook.isEmpty)
                    } label: {
                        Label("导出 / 测验", systemImage: "square.and.arrow.up")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .controlSize(.small)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
    }

    // MARK: - 15 Offline Dictionaries Grid

    private var dictionariesContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Category Filter Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categories, id: \.self) { cat in
                            let active = selectedCategory == cat
                            Button {
                                selectedCategory = cat
                            } label: {
                                Text(cat)
                                    .font(.system(size: 12, weight: active ? .bold : .medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(active ? WKTheme.accent(scheme) : WKTheme.surface(scheme))
                                    .foregroundStyle(active ? Color.white : WKTheme.ink(scheme))
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule().strokeBorder(active ? Color.clear : WKTheme.border(scheme), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 320, maximum: 440), spacing: 16)], spacing: 16) {
                    ForEach(filteredDictionaries) { dict in
                        dictionaryCard(dict)
                    }
                }
            }
            .padding(24)
        }
    }

    private func dictionaryCard(_ dict: DictionaryMeta) -> some View {
        let isActive = store.activeDictId == dict.id
        let isLoading = store.loadingDictId == dict.id

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Text(dict.category)
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(WKTheme.accent(scheme).opacity(0.12))
                    .foregroundStyle(WKTheme.accent(scheme))
                    .clipShape(Capsule())

                Spacer()

                Text("\(dict.wordCountApprox) 词 · \(dict.sizeLabel)")
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(WKTheme.muted(scheme))
            }

            Text(dict.title)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(WKTheme.ink(scheme))
                .lineLimit(2)

            Text(dict.description)
                .font(.system(size: 12.5))
                .foregroundStyle(WKTheme.muted(scheme))
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 4)

            HStack {
                if isActive {
                    Label("当前正在练习", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(WKTheme.accent(scheme))
                } else {
                    Text("100% 本地离线内置")
                        .font(.system(size: 11.5))
                        .foregroundStyle(WKTheme.muted(scheme))
                }

                Spacer()

                Button {
                    Task { await store.loadDictionary(dictId: dict.id, switchToPractice: true) }
                } label: {
                    HStack(spacing: 5) {
                        if isLoading {
                            ProgressView().controlSize(.small)
                        }
                        Text(isActive ? "继续练习" : "载入练习")
                            .font(.system(size: 12, weight: .semibold))
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(isActive ? WKTheme.emerald : WKTheme.activeBlue)
                .controlSize(.small)
                .disabled(isLoading)
            }
        }
        .frame(minHeight: 162)
        .wkCard(padding: 16, cornerRadius: 14)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(isActive ? WKTheme.accent(scheme) : Color.clear, lineWidth: 1.5)
        )
    }

    // MARK: - Personal Notebook & Ebbinghaus Queue

    private var notebookContent: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                ForEach(NotebookFilter.allCases, id: \.self) { f in
                    let active = notebookFilter == f
                    Button {
                        notebookFilter = f
                    } label: {
                        Text(f.rawValue)
                            .font(.system(size: 12, weight: active ? .bold : .medium))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(active ? WKTheme.accent(scheme) : WKTheme.surface(scheme))
                            .foregroundStyle(active ? Color.white : WKTheme.ink(scheme))
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().strokeBorder(active ? Color.clear : WKTheme.border(scheme), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("共显示 \(filteredNotebook.count) / \(store.notebook.count) 条词汇")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(WKTheme.muted(scheme))
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)

            if filteredNotebook.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "bookmark.slash")
                        .font(.system(size: 36))
                        .foregroundStyle(WKTheme.muted(scheme))
                    Text(store.notebook.isEmpty ? "生词本目前为空" : "没有符合筛选条件的生词")
                        .font(.headline)
                    Text("练习中拼错的单词会自动进入艾宾浩斯复习计划，你也可以随时点击「加入生词本」或在「文章提词」中导入。")
                        .font(.system(size: 13))
                        .foregroundStyle(WKTheme.muted(scheme))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 420)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredNotebook) { item in
                            notebookRow(item)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            }
        }
    }

    private func notebookRow(_ item: NotebookWordItem) -> some View {
        let sched = RetentionEngine.scheduleInfo(for: item)

        return HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(item.word)
                        .font(.system(size: 17, weight: .bold, design: .serif))
                        .foregroundStyle(WKTheme.ink(scheme))

                    let phon = item.phoneticAmE.isEmpty ? item.phoneticBrE : item.phoneticAmE
                    if !phon.isEmpty {
                        Text(phon)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(WKTheme.muted(scheme))
                    }

                    Button {
                        SoundManager.shared.speakWord(item.word, accent: store.settings.accent, rate: store.settings.audioRate, useOnlineVoice: store.settings.useOnlineVoice)
                    } label: {
                        Image(systemName: "speaker.wave.2")
                            .font(.system(size: 12))
                            .foregroundStyle(WKTheme.accent(scheme))
                    }
                    .buttonStyle(.plain)

                    // Ebbinghaus schedule badge
                    Text("\(sched.stageText) · \(sched.label)")
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            (sched.isMastered ? WKTheme.emerald : (sched.isOverdue ? WKTheme.crimson : (sched.isDue ? WKTheme.amber : WKTheme.muted(scheme))))
                                .opacity(0.14)
                        )
                        .foregroundStyle(sched.isMastered ? WKTheme.emerald : (sched.isOverdue ? WKTheme.crimson : (sched.isDue ? WKTheme.amber : WKTheme.muted(scheme))))
                        .clipShape(Capsule())

                    if item.verifiedMastered {
                        Label("真掌握", systemImage: "checkmark.seal.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(WKTheme.emerald)
                    }
                }

                Text([item.pos, item.meaning].filter { !$0.isEmpty }.joined(separator: " "))
                    .font(.system(size: 13.5))
                    .foregroundStyle(WKTheme.ink(scheme).opacity(0.9))

                if !item.sentence.isEmpty {
                    Text(item.sentence)
                        .font(.system(size: 12))
                        .foregroundStyle(WKTheme.muted(scheme))
                        .lineLimit(2)
                }

                HStack(spacing: 8) {
                    if item.surfaceForms.count > 1 {
                        Text("归并词形：\(item.surfaceForms.joined(separator: " / "))")
                            .font(.system(size: 11))
                            .foregroundStyle(WKTheme.muted(scheme))
                    }
                    if item.mistakeCount > 0 {
                        Text("累计错 \(item.mistakeCount) 次")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(WKTheme.crimson)
                    }
                    ForEach(item.tags, id: \.self) { tag in
                        Text("#\(tag)")
                            .font(.system(size: 11, weight: .medium))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(WKTheme.subtleSurface(scheme))
                            .clipShape(Capsule())
                    }
                }

                if editingTagWordId == item.id {
                    HStack(spacing: 6) {
                        TextField("输入标签，逗号分隔", text: $newTagInput)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 220)
                        Button("保存") {
                            let parsed = newTagInput.components(separatedBy: CharacterSet(charactersIn: ",，"))
                            store.updateWordTags(wordId: item.id, tags: parsed)
                            editingTagWordId = nil
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        Button("取消") { editingTagWordId = nil }
                            .controlSize(.small)
                    }
                    .padding(.top, 4)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                HStack(spacing: 6) {
                    Button("默写") {
                        store.practiceSingleWord(item.toWordItem())
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button {
                        store.toggleMastered(wordId: item.id)
                    } label: {
                        Image(systemName: item.isMastered ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isMastered ? WKTheme.emerald : WKTheme.muted(scheme))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help(item.isMastered ? "取消已掌握标记" : "标记为已掌握")

                    Button {
                        editingTagWordId = item.id
                        newTagInput = item.tags.joined(separator: ", ")
                    } label: {
                        Image(systemName: "tag")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("编辑标签")

                    Button(role: .destructive) {
                        store.removeNotebookWord(wordId: item.id)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("从生词本移除")
                }
            }
        }
        .wkCard(padding: 14, cornerRadius: 12)
    }

    private func exportAnki() {
        guard !store.notebook.isEmpty else {
            store.showToast("生词本为空，暂无可导出内容")
            return
        }
        let tsv = MasteryEngine.buildAnkiTSV(notebook: store.notebook)
        let name = "wordkey-anki-\(RetentionEngine.localDateKey()).tsv"
        if PersistenceStore.saveTextWithPanel(content: tsv, defaultName: name, allowedContentTypes: [.tabSeparatedText, .plainText], title: "导出 Anki 卡片 (.tsv)") != nil {
            store.showToast("已导出 Anki TSV（共 \(store.notebook.count) 词），可直接导入 Anki")
        }
    }

    private func exportCSV() {
        guard !store.notebook.isEmpty else {
            store.showToast("生词本为空，暂无可导出内容")
            return
        }
        let csv = MasteryEngine.buildCSV(notebook: store.notebook)
        let name = "wordkey-notebook-\(RetentionEngine.localDateKey()).csv"
        if PersistenceStore.saveTextWithPanel(content: csv, defaultName: name, allowedContentTypes: [.commaSeparatedText, .plainText], title: "导出词汇表 (.csv)") != nil {
            store.showToast("已导出 CSV 词汇表（共 \(store.notebook.count) 词）")
        }
    }
}
