import SwiftUI
import UniformTypeIdentifiers

struct ExtractorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.colorScheme) private var scheme

    @State private var selectedArticleId: String = OfficialCatalog.sampleArticles.first?.id ?? ""
    @State private var customMode: Bool = false
    @State private var customTitle: String = "自定义英文文章"
    @State private var customText: String = ""
    @State private var minWordLength: Int = 5
    @State private var extractedWords: [WordItem] = []
    @State private var totalTokens: Int = 0
    @State private var lookedUpWord: WordItem? = nil

    private var activeArticle: SampleWebArticle {
        OfficialCatalog.sampleArticles.first(where: { $0.id == selectedArticleId }) ?? OfficialCatalog.sampleArticles[0]
    }

    var body: some View {
        ZStack {
            WKTheme.canvas(scheme).ignoresSafeArea()

            HSplitView {
                // Left Pane: Article Reader / Custom Text Input
                leftReaderPane
                    .frame(minWidth: 420, maxWidth: .infinity)

                // Right Pane: Instant Lookup Card & Extracted Deck
                rightExtractionPane
                    .frame(minWidth: 340, idealWidth: 400, maxWidth: 480)
            }
        }
        .onAppear {
            if extractedWords.isEmpty {
                runExtraction()
            }
        }
    }

    private var leftReaderPane: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack(spacing: 10) {
                Picker("", selection: $customMode) {
                    Text("精选外刊示范").tag(false)
                    Text("粘贴 / 导入文章").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 230)

                if !customMode {
                    Picker("文章", selection: $selectedArticleId) {
                        ForEach(OfficialCatalog.sampleArticles) { art in
                            Text("\(art.category) · \(art.domain)").tag(art.id)
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: 260)
                    .onChange(of: selectedArticleId) { _, _ in
                        lookedUpWord = nil
                        runExtraction()
                    }
                } else {
                    Button {
                        importTextFile()
                    } label: {
                        Label("导入 .txt / .md", systemImage: "doc.badge.plus")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Spacer()

                Stepper("最小词长 \(minWordLength)", value: $minWordLength, in: 3...9)
                    .font(.system(size: 12))
                    .onChange(of: minWordLength) { _, _ in runExtraction() }

                Button {
                    runExtraction()
                } label: {
                    Label("一键提词", systemImage: "wand.and.stars")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(WKTheme.emerald)
                .controlSize(.small)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)

            Divider().overlay(WKTheme.border(scheme))

            if customMode {
                VStack(alignment: .leading, spacing: 10) {
                    TextField("文章标题（作为词汇来源标签）", text: $customTitle)
                        .textFieldStyle(.roundedBorder)

                    Text("粘贴任意英文新闻、论文、技术文档或课本段落，点击右上角「一键提词」即可自动过滤停用词并生成离线默写词单：")
                        .font(.system(size: 12))
                        .foregroundStyle(WKTheme.muted(scheme))

                    TextEditor(text: $customText)
                        .font(.system(size: 14, design: .serif))
                        .scrollContentBackground(.hidden)
                        .padding(12)
                        .background(WKTheme.surface(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(WKTheme.border(scheme), lineWidth: 1)
                        )
                }
                .padding(20)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 8) {
                            Text(activeArticle.category)
                                .font(.system(size: 11, weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(WKTheme.accent(scheme).opacity(0.12))
                                .foregroundStyle(WKTheme.accent(scheme))
                                .clipShape(Capsule())
                            Text("\(activeArticle.domain) · \(activeArticle.readTime)")
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(WKTheme.muted(scheme))
                        }

                        Text(activeArticle.title)
                            .font(.system(size: 24, weight: .bold, design: .serif))
                            .foregroundStyle(WKTheme.ink(scheme))

                        Text(activeArticle.subtitle)
                            .font(.system(size: 14))
                            .foregroundStyle(WKTheme.muted(scheme))

                        Divider().overlay(WKTheme.border(scheme))

                        Text("点击文章下方任意高亮词或直接从右侧词单发起默写：")
                            .font(.system(size: 12))
                            .foregroundStyle(WKTheme.muted(scheme))

                        ForEach(Array(activeArticle.paragraphs.enumerated()), id: \.offset) { _, para in
                            Text(para)
                                .font(.system(size: 15.5, design: .serif))
                                .lineSpacing(7)
                                .foregroundStyle(WKTheme.ink(scheme))
                                .textSelection(.enabled)
                        }
                    }
                    .padding(24)
                    .wkCard(padding: 0, cornerRadius: 14)
                    .padding(20)
                }
            }
        }
    }

    private var rightExtractionPane: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("提取核心生词 (\(extractedWords.count))")
                        .font(.system(size: 14, weight: .bold))
                    Text("扫描词元 \(totalTokens) 个 · 自动过滤常见停用词")
                        .font(.system(size: 11.5))
                        .foregroundStyle(WKTheme.muted(scheme))
                }
                Spacer()
                Button {
                    let title = customMode ? (customTitle.isEmpty ? "自定义文章提词" : customTitle) : activeArticle.title
                    store.loadExtractedWords(extractedWords, title: title, switchToPractice: true)
                } label: {
                    Text("载入专注练习")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(WKTheme.emerald)
                .controlSize(.small)
                .disabled(extractedWords.isEmpty)
            }
            .padding(16)

            Divider().overlay(WKTheme.border(scheme))

            if let looked = lookedUpWord {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(looked.word)
                            .font(.system(size: 18, weight: .bold, design: .serif))
                        Text(looked.phonetic(for: store.settings.accent))
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(WKTheme.muted(scheme))
                        Spacer()
                        Button {
                            SoundManager.shared.speakWord(looked.word, accent: store.settings.accent, rate: store.settings.audioRate, useOnlineVoice: store.settings.useOnlineVoice)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .foregroundStyle(WKTheme.accent(scheme))
                        }
                        .buttonStyle(.plain)
                    }

                    Text([looked.pos, looked.meaning].filter { !$0.isEmpty }.joined(separator: " "))
                        .font(.system(size: 13))

                    if !looked.sentence.isEmpty {
                        Text(looked.sentence)
                            .font(.system(size: 11.5))
                            .foregroundStyle(WKTheme.muted(scheme))
                            .lineLimit(3)
                    }

                    HStack(spacing: 8) {
                        Button("立即默写") {
                            store.practiceSingleWord(looked)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(WKTheme.emerald)
                        .controlSize(.small)

                        Button("加入生词本") {
                            store.upsertNotebookWord(looked, isFavorite: true)
                            store.showToast("已将「\(looked.word)」加入生词本")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                .padding(14)
                .background(WKTheme.accent(scheme).opacity(0.08))
                .overlay(Rectangle().frame(height: 1).foregroundStyle(WKTheme.border(scheme)), alignment: .bottom)
            }

            if extractedWords.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 30))
                        .foregroundStyle(WKTheme.muted(scheme))
                    Text("暂无提取结果")
                        .font(.subheadline.bold())
                    Text("粘贴英文文本后点击「一键提词」即可自动生成专属默写词表。")
                        .font(.caption)
                        .foregroundStyle(WKTheme.muted(scheme))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(24)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(extractedWords) { w in
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(w.word)
                                            .font(.system(size: 14, weight: .bold))
                                        if let freq = w.frequency, freq > 1 {
                                            Text("×\(freq)")
                                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                                .foregroundStyle(WKTheme.accent(scheme))
                                        }
                                        if !w.phoneticAmE.isEmpty {
                                            Text(w.phoneticAmE)
                                                .font(.system(size: 11, design: .monospaced))
                                                .foregroundStyle(WKTheme.muted(scheme))
                                        }
                                    }
                                    Text([w.pos, w.meaning].filter { !$0.isEmpty }.joined(separator: " "))
                                        .font(.system(size: 12))
                                        .foregroundStyle(WKTheme.muted(scheme))
                                        .lineLimit(1)
                                }
                                Spacer()
                                Button {
                                    store.upsertNotebookWord(w, isFavorite: true)
                                    store.showToast("已收藏「\(w.word)」")
                                } label: {
                                    Image(systemName: store.isSavedInNotebook(w) ? "bookmark.fill" : "bookmark")
                                        .foregroundStyle(store.isSavedInNotebook(w) ? WKTheme.amber : WKTheme.muted(scheme))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(lookedUpWord?.id == w.id ? WKTheme.accent(scheme).opacity(0.1) : WKTheme.surface(scheme))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(WKTheme.border(scheme), lineWidth: 1)
                            )
                            .contentShape(Rectangle())
                            .onTapGesture {
                                lookedUpWord = w
                            }
                        }
                    }
                    .padding(14)
                }

                Divider().overlay(WKTheme.border(scheme))

                HStack {
                    Button {
                        let tag = customMode ? customTitle : activeArticle.category
                        store.importWordsToNotebook(extractedWords, tag: tag)
                    } label: {
                        Label("全部收藏到生词本", systemImage: "bookmark.circle")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    Spacer()
                }
                .padding(12)
            }
        }
    }

    private func runExtraction() {
        let sourceText = customMode ? customText : activeArticle.paragraphs.joined(separator: "\n\n")
        let title = customMode ? (customTitle.isEmpty ? "自定义文章" : customTitle) : activeArticle.title
        let url = customMode ? "" : activeArticle.url
        let res = DictionaryEngine.shared.extractVocabulary(
            from: sourceText,
            sourceTitle: title,
            sourceUrl: url,
            maxWords: 80,
            minLength: minWordLength
        )
        extractedWords = res.words
        totalTokens = res.totalTokens
    }

    private func importTextFile() {
        guard let url = PersistenceStore.openFileWithPanel(allowedContentTypes: [.plainText, .text], title: "导入英文文本文件") else {
            return
        }
        if let content = try? String(contentsOf: url, encoding: .utf8) {
            customTitle = url.deletingPathExtension().lastPathComponent
            customText = content
            runExtraction()
            store.showToast("已导入「\(url.lastPathComponent)」并提取 \(extractedWords.count) 词")
        }
    }
}
