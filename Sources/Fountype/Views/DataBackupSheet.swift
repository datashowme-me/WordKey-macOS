import SwiftUI
import UniformTypeIdentifiers

struct DataBackupSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var importMode: BackupImportMode = .merge
    @State private var parsedBackup: WordKeyBackupFile? = nil
    @State private var selectedFileName: String = ""
    @State private var parseError: String = ""
    @State private var isExportingBackup: Bool = false
    @State private var exportDocument: FountypeExportDocument? = nil
    @State private var exportFilename: String = "fountype-backup.json"
    @State private var isImportingBackup: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("本地数据备份与迁移")
                        .font(.system(size: 16, weight: .bold))
                    Text("导出为 JSON 文件（自动剔除 API Key），兼容 Fountype 与 WordKey 网页版备份互导")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("关闭") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(16)

            Divider()

            VStack(alignment: .leading, spacing: 18) {
                // Export Card
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("导出完整学习备份 (.json)", systemImage: "arrow.down.doc.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text("包含 \(store.notebook.count) 条生词与艾宾浩斯进度、\(store.checkIns.count) 天打卡、\(store.reviewEvents.count) 条复习事件及成就徽章。")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        exportBackupJSON()
                    } label: {
                        Label("导出备份", systemImage: "square.and.arrow.up")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(WKTheme.emerald)
                }
                .wkCard(padding: 16, cornerRadius: 12)

                // Import Card
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("从 JSON 备份文件恢复", systemImage: "arrow.up.doc.fill")
                                .font(.system(size: 14, weight: .bold))
                            Text("支持智能合并（保留双方最新掌握度与打卡）或完整覆盖恢复。")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("选择备份文件...") {
                            chooseBackupFile()
                        }
                        .buttonStyle(.bordered)
                    }

                    Picker("导入模式", selection: $importMode) {
                        ForEach(BackupImportMode.allCases) { m in
                            Text(m.label).tag(m)
                        }
                    }
                    #if os(macOS)
                    .pickerStyle(.radioGroup)
                    #else
                    .pickerStyle(.segmented)
                    #endif

                    if !parseError.isEmpty {
                        Label(parseError, systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(WKTheme.crimson)
                    }

                    if let parsed = parsedBackup {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("已验证备份文件：\(selectedFileName)", systemImage: "checkmark.circle.fill")
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(WKTheme.emerald)

                            Text("生词 \(parsed.payload.notebook.count) 条 · 打卡 \(parsed.payload.checkIns.count) 天 · 累计拼写 \(parsed.payload.totalPracticed) 词 · 导出时间 \(parsed.exportedAt)")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)

                            HStack {
                                Spacer()
                                Button("确认执行导入") {
                                    store.importBackup(parsed, mode: importMode)
                                    dismiss()
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(WKTheme.activeBlue)
                            }
                        }
                        .padding(12)
                        .background(WKTheme.emerald.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
                .wkCard(padding: 16, cornerRadius: 12)

                Spacer()
            }
            .padding(20)
        }
        #if os(macOS)
        .frame(width: 580, height: 460)
        #endif
        .fileExporter(
            isPresented: $isExportingBackup,
            document: exportDocument,
            contentType: .json,
            defaultFilename: exportFilename
        ) { result in
            if case .success = result {
                store.showToast("已成功导出备份文件 \(exportFilename)")
            }
        }
        .fileImporter(
            isPresented: $isImportingBackup,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                loadBackup(from: url)
            }
        }
    }

    private func exportBackupJSON() {
        let backup = RetentionEngine.buildBackupFile(payload: store.currentBackupPayload)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(backup) else {
            store.showToast("备份序列化失败")
            return
        }
        exportFilename = "fountype-backup-\(RetentionEngine.localDateKey()).json"
        exportDocument = FountypeExportDocument(data: data)
        isExportingBackup = true
    }

    private func chooseBackupFile() {
        isImportingBackup = true
    }

    private func loadBackup(from url: URL) {
        selectedFileName = url.lastPathComponent
        Task {
            let result: Result<WordKeyBackupFile, Error> = await Task.detached(priority: .userInitiated) {
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                do {
                    let data = try Data(contentsOf: url)
                    let decoded = try JSONDecoder().decode(WordKeyBackupFile.self, from: data)
                    return .success(decoded)
                } catch {
                    return .failure(error)
                }
            }.value

            switch result {
            case .success(let decoded):
                guard decoded.app == "fountype" || decoded.app == "wordkey" else {
                    parseError = "该 JSON 文件不是有效的 Fountype / WordKey 备份格式。"
                    parsedBackup = nil
                    return
                }
                parseError = ""
                parsedBackup = decoded
            case .failure(let error):
                parseError = "无法解析备份文件：\(error.localizedDescription)"
                parsedBackup = nil
            }
        }
    }
}
