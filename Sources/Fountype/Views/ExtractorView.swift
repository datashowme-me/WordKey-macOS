import SwiftUI
import UniformTypeIdentifiers

/// Concept Board Screen 08: ExtractorView · Split Article Vocab Extractor with Status Tabs & Sticky CTA
struct ExtractorView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) private var scheme

    @State private var selectedArticleId: String = OfficialCatalog.sampleArticles.first?.id ?? ""
    @State private var customMode: Bool = false
    @State private var customTitle: String = "自定义英文文章"
    @State private var customText: String = ""
    @State private var minWordLength: Int = 5
    @State private var extractedWords: [WordItem] = []
    @State private var totalTokens: Int = 0
    @State private var statusFilter: ExtractStatusFilter = .all
    @State private var lookedUpWord: WordItem? = nil
    @State private var isImportingTextFile: Bool = false

    enum ExtractStatusFilter: String, CaseIterable {
        case all = "全部"
        case newWord = "新词"
        case learning = "学习中"
        case mastered = "已掌握"
    }

    private var activeArticle: SampleWebArticle {
        OfficialCatalog.sampleArticles.first(where: { $0.id == selectedArticleId }) ?? OfficialCatalog.sampleArticles[0]
    }

    private func status(for word: WordItem) -> ExtractStatusFilter {
        let lemma = MasteryEngine.normalizeLemma(word.word)
        if let nb = store.notebook.first(where: { $0.word.lowercased() == word.word.lowercased() || (lemma.count >= 3 && $0.lemma.lowercased() == lemma) }) {
            return nb.isMastered ? .mastered : .learning
        }
        return .newWord
    }

    private var filteredExtracted: [WordItem] {
        guard statusFilter != .all else { return extractedWords }
        return extractedWords.filter { status(for: $0) == statusFilter }
    }

    var body: some View {
        ZStack {
            WKTheme.canvas(scheme).ignoresSafeArea()

            #if os(macOS)
            HSplitView {
                leftArticlePane
                    .frame(minWidth: 420, maxWidth: .infinity)
                rightExtractedPane
                    .frame(minWidth: 350, idealWidth: 410, maxWidth: 490)
            }
            #else
            GeometryReader { geo in
                if geo.size.width >= 760 {
                    HStack(spacing: 0) {
                        leftArticlePane
                            .frame(maxWidth: .infinity)
                        Divider().overlay(WKTheme.border(scheme))
                        rightExtractedPane
                            .frame(width: min(400, geo.size.width * 0.42))
                    }
                } else {
                    VStack(spacing: 0) {
                        leftArticlePane
                            .frame(maxHeight: geo.size.height * 0.48)
                        Divider().overlay(WKTheme.border(scheme))
                        rightExtractedPane
                            .frame(maxHeight: .infinity)
                    }
                }
            }
            #endif
        }
        .onAppear {
            if extractedWords.isEmpty { runExtraction() }
        }
    }

    private var leftArticlePane: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Picker("", selection: $customMode) {
                    Text("外刊示范").tag(false)
                    Text("粘贴 / 导入").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 190)

                if !customMode {
                    Picker("文章", selection: $selectedArticleId) {
                        ForEach(OfficialCatalog.sampleArticles) { art in
                            Text("\(art.category) · \(art.domain)").tag(art.id)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: 250)
                    .onChange(of: selectedArticleId) { _, _ in
                        lookedUpWord = nil
                        runExtraction()
                    }
                } else {
                    Button {
                        importTextFile()
                    } label: {
                        Label("导入 .txt/.md", systemImage: "doc.badge.plus")
                            .font(.system(size: 12))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Spacer()

                Stepper("词长 ≥ \(minWordLength)", value: $minWordLength, in: 3...9)
                    .font(.system(size: 11.5))
                    .onChange(of: minWordLength) { _, _ in runExtraction() }

                Button {
                    runExtraction()
                } label: {
                    Label("重新提取", systemImage: "wand.and.stars")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)

            Divider().overlay(WKTheme.border(scheme))

            if customMode {
                VStack(alignment: .leading, spacing: 10) {
                    TextField("文章标题（作为词汇来源标注）", text: $customTitle)
                        .textFieldStyle(.roundedBorder)

                    TextEditor(text: $customText)
                        .font(.system(size: 14.5, design: .serif))
                        .scrollContentBackground(.hidden)
                        .padding(14)
                        .background(WKTheme.surface(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(WKTheme.border(scheme), lineWidth: 1))
                }
                .padding(20)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Article")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(WKTheme.accent(scheme))
                            Text(activeArticle.title)
                                .font(.system(size: 22, weight: .bold, design: .serif))
                                .foregroundStyle(WKTheme.ink(scheme))
                            Text("\(activeArticle.category) · \(activeArticle.domain) · \(activeArticle.readTime)")
                                .font(.system(size: 12))
                                .foregroundStyle(WKTheme.muted(scheme))
                        }

                        Divider().overlay(WKTheme.border(scheme))

                        ForEach(Array(activeArticle.paragraphs.enumerated()), id: \.offset) { _, para in
                            Text(para)
                                .font(.system(size: 15.5, design: .serif))
                                .lineSpacing(7.5)
                                .foregroundStyle(WKTheme.ink(scheme).opacity(0.92))
                                .textSelection(.enabled)
                        }
                    }
                    .padding(28)
                    .wkCard(padding: 0, cornerRadius: 14)
                    .padding(20)
                }
            }
        }
    }

    private var rightExtractedPane: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("提取核心词汇")
                            .font(.system(size: 15, weight: .bold))
                        Text("共提取 \(extractedWords.count) 词（扫描 \(totalTokens) 词元）")
                            .font(.system(size: 11.5))
                            .foregroundStyle(WKTheme.muted(scheme))
                    }
                    Spacer()
                }

                // Filter Chips: All / New / Learning / Mastered (Screen 08)
                HStack(spacing: 6) {
                    ForEach(ExtractStatusFilter.allCases, id: \.self) { f in
                        let count = f == .all ? extractedWords.count : extractedWords.filter { status(for: $0) == f }.count
                        let active = statusFilter == f
                        Button {
                            statusFilter = f
                        } label: {
                            Text("\(f.rawValue) (\(count))")
                                .font(.system(size: 11, weight: active ? .bold : .medium))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(active ? WKTheme.accent(scheme) : WKTheme.subtleSurface(scheme))
                                .foregroundStyle(active ? .white : WKTheme.ink(scheme))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)

            Divider().overlay(WKTheme.border(scheme))

            // Instant Lookup Card if a word is clicked
            if let looked = lookedUpWord {
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text(looked.word)
                            .font(.system(size: 17, weight: .bold, design: .serif))
                        Text(looked.phonetic(for: store.settings.accent))
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(WKTheme.muted(scheme))
                        Spacer()
                        Button {
                            SoundManager.shared.speakWord(looked.word, accent: store.settings.accent, rate: store.settings.audioRate)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill").foregroundStyle(WKTheme.accent(scheme))
                        }
                        .buttonStyle(.plain)
                    }
                    Text([looked.pos, looked.meaning].filter { !$0.isEmpty }.joined(separator: " "))
                        .font(.system(size: 12.5))
                    HStack(spacing: 8) {
                        Button("立即默写") { store.practiceSingleWord(looked) }
                            .buttonStyle(.borderedProminent).tint(WKTheme.emerald).controlSize(.small)
                        Button("收藏生词") {
                            store.upsertNotebookWord(looked, isFavorite: true)
                            store.showToast("已收藏「\(looked.word)」")
                        }
                        .buttonStyle(.bordered).controlSize(.small)
                    }
                }
                .padding(14)
                .background(WKTheme.accent(scheme).opacity(0.08))
                .overlay(Rectangle().frame(height: 1).foregroundStyle(WKTheme.border(scheme)), alignment: .bottom)
            }

            if filteredExtracted.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 28))
                        .foregroundStyle(WKTheme.muted(scheme))
                    Text("当前筛选下无词汇")
                        .font(.subheadline.bold())
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(filteredExtracted) { w in
                            let st = status(for: w)
                            let pillTint: Color = st == .mastered ? WKTheme.accent(scheme) : (st == .learning ? WKTheme.amber : WKTheme.activeBlue)
                            HStack(alignment: .top, spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(w.word)
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(WKTheme.ink(scheme))
                                        if let freq = w.frequency, freq > 1 {
                                            Text("×\(freq)")
                                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                                .foregroundStyle(WKTheme.muted(scheme))
                                        }
                                    }
                                    Text([w.pos, w.meaning].filter { !$0.isEmpty }.joined(separator: " "))
                                        .font(.system(size: 12))
                                        .foregroundStyle(WKTheme.muted(scheme))
                                        .lineLimit(2)
                                }
                                Spacer()
                                Text(st.rawValue)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(pillTint.opacity(0.13))
                                    .foregroundStyle(pillTint)
                                    .clipShape(Capsule())
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                            .background(lookedUpWord?.id == w.id ? WKTheme.accent(scheme).opacity(0.08) : Color.clear)
                            .contentShape(Rectangle())
                            .onTapGesture { lookedUpWord = w }

                            Divider().overlay(WKTheme.border(scheme).opacity(0.55))
                        }
                    }
                }
            }

            Divider().overlay(WKTheme.border(scheme))

            // Full-Width Sticky Primary CTA (Screen 08)
            VStack(spacing: 8) {
                Button {
                    let target = filteredExtracted.isEmpty ? extractedWords : filteredExtracted
                    let title = customMode ? (customTitle.isEmpty ? "自定义文章提词" : customTitle) : activeArticle.title
                    store.loadExtractedWords(target, title: title, switchToPractice: true)
                } label: {
                    Label("导入到专注练习词表 (\(filteredExtracted.count) 词)", systemImage: "arrow.right.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(WKTheme.emerald)
                .controlSize(.large)
                .disabled(filteredExtracted.isEmpty)

                Button {
                    let tag = customMode ? customTitle : activeArticle.category
                    store.importWordsToNotebook(filteredExtracted, tag: tag)
                } label: {
                    Text("同时加入生词本并开启艾宾浩斯计划")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(WKTheme.muted(scheme))
                }
                .buttonStyle(.plain)
                .disabled(filteredExtracted.isEmpty)
            }
            .padding(14)
        }
        .background(WKTheme.surface(scheme))
        .fileImporter(
            isPresented: $isImportingTextFile,
            allowedContentTypes: [.plainText, .text],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                loadImportedTextFile(url)
            }
        }
    }

    private func runExtraction() {
        let sourceText = customMode ? customText : activeArticle.paragraphs.joined(separator: "\n\n")
        let title = customMode ? (customTitle.isEmpty ? "自定义文章" : customTitle) : activeArticle.title
        let url = customMode ? "" : activeArticle.url
        let res = DictionaryEngine.shared.extractVocabulary(
            from: sourceText, sourceTitle: title, sourceUrl: url, maxWords: 80, minLength: minWordLength
        )
        extractedWords = res.words
        totalTokens = res.totalTokens
    }

    private func importTextFile() {
        isImportingTextFile = true
    }

    private func loadImportedTextFile(_ url: URL) {
        Task {
            let content = await Task.detached(priority: .userInitiated) {
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                return try? String(contentsOf: url, encoding: .utf8)
            }.value
            if let content {
                customTitle = url.deletingPathExtension().lastPathComponent
                customText = content
                runExtraction()
                store.showToast("已导入「\(url.lastPathComponent)」并提取 \(extractedWords.count) 词")
            }
        }
    }
}
