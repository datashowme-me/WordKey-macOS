import SwiftUI
import UniformTypeIdentifiers

/// Concept Board Screen 07: LibraryView · Decks with Progress Bars & 6-Stage Dot Notebook
struct LibraryView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) private var scheme
    @Environment(\.appearsActive) private var appearsActive

    @State private var selectedTab: LibraryTab = .decks
    @State private var selectedCategory: String = "全部"
    @State private var searchText: String = ""
    @State private var notebookFilter: NotebookFilter = .all
    @State private var editingTagWordId: String? = nil
    @State private var newTagInput: String = ""
    @State private var isExportingFile: Bool = false
    @State private var exportDocument: FountypeExportDocument? = nil
    @State private var exportContentType: UTType = .plainText
    @State private var exportFilename: String = "fountype-export.tsv"
    @State private var exportSuccessToast: String = ""

    enum LibraryTab: String, CaseIterable {
        case decks = "离线词库"
        case notebook = "6 阶生词本"
    }

    enum NotebookFilter: String, CaseIterable {
        case all = "全部"
        case due = "今日到期"
        case unmastered = "学习中"
        case verified = "真掌握"
        case favorites = "已收藏"
    }

    private var categories: [String] {
        var seen: [String] = ["全部"]
        for d in OfficialCatalog.dictionaries where !seen.contains(d.category) {
            seen.append(d.category)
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
                headerToolbar
                Divider().overlay(WKTheme.border(scheme))

                if selectedTab == .decks {
                    decksAndRecentOverview
                } else {
                    notebookFullView
                }
            }
        }
        .fileExporter(
            isPresented: $isExportingFile,
            document: exportDocument,
            contentType: exportContentType,
            defaultFilename: exportFilename
        ) { result in
            if case .success = result, !exportSuccessToast.isEmpty {
                store.showToast(exportSuccessToast)
            }
        }
    }

    private var headerToolbar: some View {
        HStack(spacing: 14) {
            Picker("", selection: $selectedTab) {
                Text("\(OfficialCatalog.dictionaries.count) 套词库").tag(LibraryTab.decks)
                Text("生词本 (\(store.notebook.count))").tag(LibraryTab.notebook)
            }
            .pickerStyle(.segmented)
            .frame(width: 240)

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12))
                    .foregroundStyle(WKTheme.muted(scheme))
                TextField(selectedTab == .decks ? "搜索词库名称、年级、考试..." : "搜索单词、词根、释义或标签...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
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
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(WKTheme.border(scheme), lineWidth: 1))
            .frame(maxWidth: 300)

            Spacer()

            HStack(spacing: 8) {
                Button {
                    store.startEbbinghausReview()
                } label: {
                    Label("今日复习 (\(store.dueWords.count))", systemImage: "brain.head.profile")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(WKTheme.emerald)
                .controlSize(.small)

                Menu {
                    Button("导出 Anki 卡片 (.tsv)") { exportAnki() }
                    Button("导出 Excel 表格 (.csv)") { exportCSV() }
                    Divider()
                    Button("生词本无提示独立测试") {
                        let list = (filteredNotebook.isEmpty ? store.notebook : filteredNotebook).map { $0.toWordItem() }
                        store.startIndependentExam(targetWords: list, title: "生词本独立测试 (\(list.count) 词)")
                    }
                    .disabled(store.notebook.isEmpty)
                } label: {
                    Label("导出 / 测验", systemImage: "square.and.arrow.up")
                        .font(.system(size: 12))
                }
                .controlSize(.small)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    // MARK: - Decks Grid + Compact Recent 6-Stage Entries Table (Screen 07)

    private var decksAndRecentOverview: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("词库与学习进度")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(WKTheme.ink(scheme))
                    let totalCatalogWords = OfficialCatalog.dictionaries.reduce(0) { $0 + $1.wordCountApprox }
                    let catalogCount = OfficialCatalog.dictionaries.count + 1 // + 精选核心词表
                    Text("\(catalogCount) 套内置离线词库 · 共约 \(totalCatalogWords) 词 · 100% 本地秒开")
                        .font(.system(size: 12))
                        .foregroundStyle(WKTheme.muted(scheme))
                }

                // Category Filter Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(categories, id: \.self) { cat in
                            let active = selectedCategory == cat
                            Button {
                                selectedCategory = cat
                            } label: {
                                Text(cat)
                                    .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 5)
                                    .background(active ? WKTheme.accent(scheme) : WKTheme.surface(scheme))
                                    .foregroundStyle(active ? .white : WKTheme.ink(scheme))
                                    .clipShape(Capsule())
                                    .overlay(Capsule().strokeBorder(active ? Color.clear : WKTheme.border(scheme), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // 3-Column Sleek Deck Cards with Progress Bars
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 255, maximum: 360), spacing: 14)], spacing: 14) {
                    ForEach(filteredDictionaries) { dict in
                        deckProgressCard(dict)
                    }
                }

                // Recent Entries & 6-Stage Progress Table (matching bottom half of Screen 07)
                if !store.notebook.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("最近生词与 6 阶艾宾浩斯进度")
                                .font(.system(size: 14.5, weight: .bold))
                            Spacer()
                            Button("查看全部 \(store.notebook.count) 词 →") {
                                selectedTab = .notebook
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(WKTheme.accent(scheme))
                        }

                        notebookTableCard(items: Array(store.notebook.prefix(6)))
                    }
                    .padding(.top, 4)
                }
            }
            .padding(24)
        }
    }

    private func deckProgressCard(_ dict: DictionaryMeta) -> some View {
        let isActive = store.activeDictId == dict.id
        let isLoading = store.loadingDictId == dict.id
        let prog = store.deckProgress(for: dict.id)
        let pct = Int(round(prog.percent * 100))

        return Button {
            Task { await store.loadDictionary(dictId: dict.id, switchToPractice: true) }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(dict.shortTitle)
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundStyle(WKTheme.ink(scheme))
                            .lineLimit(1)
                        Text("\(dict.wordCountApprox) 词 · \(dict.category)")
                            .font(.system(size: 11.5))
                            .foregroundStyle(WKTheme.muted(scheme))
                    }
                    Spacer()
                    if isLoading {
                        ProgressView().controlSize(.small)
                    } else if isActive {
                        Text("练习中")
                            .font(.system(size: 10.5, weight: .bold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(WKTheme.accent(scheme).opacity(0.14))
                            .foregroundStyle(WKTheme.accent(scheme))
                            .clipShape(Capsule())
                    }
                }

                // Slim progress bar + percentage
                HStack(spacing: 8) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(WKTheme.subtleSurface(scheme))
                            Capsule()
                                .fill(prog.due > 0 ? WKTheme.amber : WKTheme.accent(scheme))
                                .frame(width: max(prog.practiced > 0 ? 8 : 0, geo.size.width * prog.percent))
                        }
                    }
                    .frame(height: 5)

                    Text("\(pct)%")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(WKTheme.muted(scheme))
                        .frame(width: 32, alignment: .trailing)
                }

                HStack {
                    if prog.due > 0 {
                        Text("\(prog.due) 词今日待复习")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(WKTheme.amber)
                    } else if prog.practiced > 0 {
                        Text("已记录 \(prog.practiced) 词 · 离线可用")
                            .font(.system(size: 11))
                            .foregroundStyle(WKTheme.muted(scheme))
                    } else {
                        Text(dict.description)
                            .font(.system(size: 11))
                            .foregroundStyle(WKTheme.muted(scheme))
                            .lineLimit(1)
                    }
                    Spacer()
                }
            }
            .wkCard(padding: 14, cornerRadius: 12)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isActive ? WKTheme.accent(scheme) : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
    }

    // MARK: - Full 6-Stage Notebook View

    private var notebookFullView: some View {
        VStack(spacing: 0) {
            HStack(spacing: 7) {
                ForEach(NotebookFilter.allCases, id: \.self) { f in
                    let active = notebookFilter == f
                    Button {
                        notebookFilter = f
                    } label: {
                        Text(f.rawValue)
                            .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(active ? WKTheme.accent(scheme) : WKTheme.surface(scheme))
                            .foregroundStyle(active ? .white : WKTheme.ink(scheme))
                            .clipShape(Capsule())
                            .overlay(Capsule().strokeBorder(active ? Color.clear : WKTheme.border(scheme), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("显示 \(filteredNotebook.count) / \(store.notebook.count) 词")
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundStyle(WKTheme.muted(scheme))
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)

            if filteredNotebook.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "bookmark.slash")
                        .font(.system(size: 32))
                        .foregroundStyle(WKTheme.muted(scheme))
                    Text(store.notebook.isEmpty ? "生词本目前为空" : "没有符合筛选条件的生词")
                        .font(.headline)
                    Text("练习中拼错的单词会自动进入 6 阶艾宾浩斯复习表，也可按 ⌘S 随时收藏当前词。")
                        .font(.system(size: 12.5))
                        .foregroundStyle(WKTheme.muted(scheme))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    notebookTableCard(items: filteredNotebook)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 24)
                }
            }
        }
    }

    private func notebookTableCard(items: [NotebookWordItem]) -> some View {
        VStack(spacing: 0) {
            // Table Header Row (Screen 07 style)
            HStack(spacing: 12) {
                Text("单词 / 词形").frame(width: 170, alignment: .leading)
                Text("释义与标签").frame(maxWidth: .infinity, alignment: .leading)
                Text("来源").frame(width: 130, alignment: .leading)
                Text("状态").frame(width: 82, alignment: .leading)
                Text("6 阶进度").frame(width: 88, alignment: .leading)
                Text("操作").frame(width: 122, alignment: .trailing)
            }
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(WKTheme.muted(scheme))
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(WKTheme.subtleSurface(scheme).opacity(0.65))

            Divider().overlay(WKTheme.border(scheme))

            ForEach(items) { item in
                notebookTableRow(item)
                Divider().overlay(WKTheme.border(scheme).opacity(0.6))
            }
        }
        .background(WKTheme.surface(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(WKTheme.border(scheme), lineWidth: 1))
    }

    private func notebookTableRow(_ item: NotebookWordItem) -> some View {
        let sched = RetentionEngine.scheduleInfo(for: item)

        return VStack(spacing: 0) {
            HStack(spacing: 12) {
                // Col 1: Word + Audio
                HStack(spacing: 6) {
                    Button {
                        SoundManager.shared.speakWord(item.word, accent: store.settings.accent, rate: store.settings.audioRate)
                    } label: {
                        Image(systemName: "speaker.wave.2")
                            .font(.system(size: 11))
                            .foregroundStyle(WKTheme.accent(scheme))
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.word)
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(WKTheme.ink(scheme))
                            .lineLimit(1)
                        if item.surfaceForms.count > 1 {
                            Text(item.surfaceForms.prefix(2).joined(separator: ", "))
                                .font(.system(size: 10.5))
                                .foregroundStyle(WKTheme.muted(scheme))
                                .lineLimit(1)
                        }
                    }
                }
                .frame(width: 170, alignment: .leading)

                // Col 2: Meaning & tags
                VStack(alignment: .leading, spacing: 2) {
                    Text([item.pos, item.meaning].filter { !$0.isEmpty }.joined(separator: " "))
                        .font(.system(size: 12.5))
                        .foregroundStyle(WKTheme.ink(scheme).opacity(0.9))
                        .lineLimit(1)
                    if !item.tags.isEmpty {
                        HStack(spacing: 4) {
                            ForEach(item.tags.prefix(3), id: \.self) { t in
                                Text("#\(t)")
                                    .font(.system(size: 10))
                                    .foregroundStyle(WKTheme.muted(scheme))
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Col 3: Source Deck
                Text(item.sourceTitle ?? "生词本")
                    .font(.system(size: 11.5))
                    .foregroundStyle(WKTheme.muted(scheme))
                    .lineLimit(1)
                    .frame(width: 130, alignment: .leading)

                // Col 4: Status Pill
                let pillColor: Color = sched.isMastered ? WKTheme.accent(scheme) : (sched.isOverdue ? WKTheme.crimson : (sched.isDue ? WKTheme.amber : WKTheme.muted(scheme)))
                Text(sched.label)
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(pillColor.opacity(0.13))
                    .foregroundStyle(pillColor)
                    .clipShape(Capsule())
                    .frame(width: 82, alignment: .leading)

                // Col 5: 6-Dot Ebbinghaus Stage Indicator (••••○○)
                HStack(spacing: 4) {
                    ForEach(0..<RetentionEngine.maxStage, id: \.self) { idx in
                        Circle()
                            .fill(idx < item.reviewStage ? WKTheme.accent(scheme) : WKTheme.border(scheme))
                            .frame(width: 6.5, height: 6.5)
                    }
                }
                .frame(width: 88, alignment: .leading)
                .help("艾宾浩斯阶段：\(item.reviewStage)/\(RetentionEngine.maxStage)")

                // Col 6: Quick Row Actions
                HStack(spacing: 5) {
                    Button("默写") {
                        store.practiceSingleWord(item.toWordItem())
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                    Button {
                        store.toggleMastered(wordId: item.id)
                    } label: {
                        Image(systemName: item.isMastered ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isMastered ? WKTheme.accent(scheme) : WKTheme.muted(scheme))
                    }
                    .buttonStyle(.plain)
                    .help(item.isMastered ? "取消已掌握" : "标记已掌握")

                    Button {
                        editingTagWordId = (editingTagWordId == item.id) ? nil : item.id
                        newTagInput = item.tags.joined(separator: ", ")
                    } label: {
                        Image(systemName: "tag")
                            .font(.system(size: 11))
                            .foregroundStyle(WKTheme.muted(scheme))
                    }
                    .buttonStyle(.plain)
                    .help("编辑标签")

                Button {
                    store.removeNotebookWord(wordId: item.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                        .foregroundStyle(WKTheme.muted(scheme))
                }
                .buttonStyle(.plain)
                .help("删除（支持 ⌘Z 或 Toast 撤销）")
                }
                .frame(width: 122, alignment: .trailing)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            if editingTagWordId == item.id {
                HStack(spacing: 8) {
                    TextField("输入标签，逗号分隔（如 高频, 易错）", text: $newTagInput)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 260)
                    Button("保存标签") {
                        let parsed = newTagInput.components(separatedBy: CharacterSet(charactersIn: ",，"))
                        store.updateWordTags(wordId: item.id, tags: parsed)
                        editingTagWordId = nil
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(WKTheme.emerald)
                    .controlSize(.small)
                    Button("取消") { editingTagWordId = nil }
                        .controlSize(.small)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
            }
        }
    }

    private func exportAnki() {
        guard !store.notebook.isEmpty else { store.showToast("生词本为空"); return }
        let tsv = MasteryEngine.buildAnkiTSV(notebook: store.notebook)
        exportFilename = "fountype-anki-\(RetentionEngine.localDateKey()).tsv"
        exportContentType = .tabSeparatedText
        exportDocument = FountypeExportDocument(text: tsv)
        exportSuccessToast = "已导出 Anki TSV（共 \(store.notebook.count) 词）"
        isExportingFile = true
    }

    private func exportCSV() {
        guard !store.notebook.isEmpty else { store.showToast("生词本为空"); return }
        let csv = MasteryEngine.buildCSV(notebook: store.notebook)
        exportFilename = "fountype-notebook-\(RetentionEngine.localDateKey()).csv"
        exportContentType = .commaSeparatedText
        exportDocument = FountypeExportDocument(text: csv)
        exportSuccessToast = "已导出 CSV 词汇表（共 \(store.notebook.count) 词）"
        isExportingFile = true
    }
}
