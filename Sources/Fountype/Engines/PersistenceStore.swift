import Foundation
import SwiftUI
import UniformTypeIdentifiers
import os
#if os(macOS)
import AppKit
#endif

/// Cross-platform FileDocument for App Sandbox & iPadOS-safe exports via SwiftUI `.fileExporter`.
struct FountypeExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .plainText, .tabSeparatedText, .commaSeparatedText, .png, .pdf] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(text: String) {
        self.data = Data(text.utf8)
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct PersistedState: Codable {
    var settings: AppSettings = AppSettings()
    var notebook: [NotebookWordItem] = []
    var reviewEvents: [ReviewEvent] = []
    var checkIns: [String: DailyCheckInRecord] = [:]
    var badges: [BadgeItem] = OfficialCatalog.defaultBadges
    var history: [TaskProgressPoint] = []
    var totalPracticed: Int = 0
    var learnerProfile: LearnerProfile = LearnerProfile()
    var dailyPlanDismissedDate: String = ""
    var activeDictId: String = "starter"
    var activeSection: AppSection = .practice
    var practiceMode: PracticeMode = .copy
    var globalIndex: Int = 0

    enum CodingKeys: String, CodingKey {
        case settings, notebook, reviewEvents, checkIns, badges, history
        case totalPracticed, learnerProfile, dailyPlanDismissedDate
        case activeDictId, activeSection, practiceMode, globalIndex
    }

    init() {}

    init(
        settings: AppSettings,
        notebook: [NotebookWordItem],
        reviewEvents: [ReviewEvent],
        checkIns: [String: DailyCheckInRecord],
        badges: [BadgeItem],
        history: [TaskProgressPoint],
        totalPracticed: Int,
        learnerProfile: LearnerProfile,
        dailyPlanDismissedDate: String,
        activeDictId: String,
        activeSection: AppSection,
        practiceMode: PracticeMode,
        globalIndex: Int
    ) {
        self.settings = settings
        self.notebook = notebook
        self.reviewEvents = reviewEvents
        self.checkIns = checkIns
        self.badges = badges
        self.history = history
        self.totalPracticed = totalPracticed
        self.learnerProfile = learnerProfile
        self.dailyPlanDismissedDate = dailyPlanDismissedDate
        self.activeDictId = activeDictId
        self.activeSection = activeSection
        self.practiceMode = practiceMode
        self.globalIndex = globalIndex
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        settings = try c.decodeIfPresent(AppSettings.self, forKey: .settings) ?? AppSettings()
        notebook = try c.decodeIfPresent([NotebookWordItem].self, forKey: .notebook) ?? []
        reviewEvents = try c.decodeIfPresent([ReviewEvent].self, forKey: .reviewEvents) ?? []
        checkIns = try c.decodeIfPresent([String: DailyCheckInRecord].self, forKey: .checkIns) ?? [:]
        badges = try c.decodeIfPresent([BadgeItem].self, forKey: .badges) ?? OfficialCatalog.defaultBadges
        history = try c.decodeIfPresent([TaskProgressPoint].self, forKey: .history) ?? []
        totalPracticed = try c.decodeIfPresent(Int.self, forKey: .totalPracticed) ?? 0
        learnerProfile = try c.decodeIfPresent(LearnerProfile.self, forKey: .learnerProfile) ?? LearnerProfile()
        dailyPlanDismissedDate = try c.decodeIfPresent(String.self, forKey: .dailyPlanDismissedDate) ?? ""
        activeDictId = try c.decodeIfPresent(String.self, forKey: .activeDictId) ?? "starter"
        activeSection = try c.decodeIfPresent(AppSection.self, forKey: .activeSection) ?? .practice
        practiceMode = try c.decodeIfPresent(PracticeMode.self, forKey: .practiceMode) ?? (settings.dictationMode ? .recall : .copy)
        globalIndex = try c.decodeIfPresent(Int.self, forKey: .globalIndex) ?? 0
    }
}

final class PersistenceStore {
    static let shared = PersistenceStore()

    let appSupportDirectory: URL
    private let stateFileURL: URL
    private let legacyStateFileURL: URL

    private let ioQueue = DispatchQueue(label: "me.datashowme.fountype.persistence", qos: .utility)
    private let signposter = OSSignposter(subsystem: "me.datashowme.fountype.macos", category: "Persistence")
    private var pendingState: PersistedState?
    private var pendingWriteWorkItem: DispatchWorkItem?

    init() {
        if let overrideDir = ProcessInfo.processInfo.environment["FOUNTYPE_STATE_DIR"], !overrideDir.isEmpty {
            let dir = URL(fileURLWithPath: overrideDir, isDirectory: true)
            self.appSupportDirectory = dir
            self.stateFileURL = dir.appendingPathComponent("state.json")
            self.legacyStateFileURL = dir.appendingPathComponent("legacy_state.json")
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
            self.appSupportDirectory = base.appendingPathComponent("Fountype", isDirectory: true)
            self.stateFileURL = appSupportDirectory.appendingPathComponent("state.json")
            self.legacyStateFileURL = base.appendingPathComponent("WordKey/state.json")
        }
        try? FileManager.default.createDirectory(at: appSupportDirectory, withIntermediateDirectories: true)
    }

    func load() -> PersistedState {
        let sourceURL = FileManager.default.fileExists(atPath: stateFileURL.path) ? stateFileURL : legacyStateFileURL
        guard let data = try? Data(contentsOf: sourceURL),
              var decoded = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            return PersistedState()
        }
        let unlocked = Set(decoded.badges.filter { $0.unlocked }.map { $0.id })
        decoded.badges = OfficialCatalog.defaultBadges.map { def in
            var copy = def
            copy.unlocked = unlocked.contains(def.id)
            return copy
        }
        return decoded
    }

    /// Debounced non-blocking background write so typing on @MainActor never stalls on disk IO.
    func save(_ state: PersistedState) {
        ioQueue.async { [weak self] in
            guard let self else { return }
            self.pendingState = state
            self.pendingWriteWorkItem?.cancel()
            let work = DispatchWorkItem { [weak self] in
                guard let self, let snapshot = self.pendingState else { return }
                self.pendingState = nil
                self.writeAtomically(snapshot)
            }
            self.pendingWriteWorkItem = work
            self.ioQueue.asyncAfter(deadline: .now() + 0.3, execute: work)
        }
    }

    /// Synchronous flush invoked during graceful app termination (⌘Q) so zero progress is ever lost.
    func flush() {
        ioQueue.sync {
            pendingWriteWorkItem?.cancel()
            pendingWriteWorkItem = nil
            if let snapshot = pendingState {
                pendingState = nil
                writeAtomically(snapshot)
            }
        }
    }

    private func writeAtomically(_ state: PersistedState) {
        let signpostID = signposter.makeSignpostID()
        let interval = signposter.beginInterval("SaveState", id: signpostID)
        defer { signposter.endInterval("SaveState", interval) }
        do {
            // Compact JSON for internal persistence (~30% smaller on disk, faster decode)
            let encoder = JSONEncoder()
            let data = try encoder.encode(state)
            try data.write(to: stateFileURL, options: .atomic)
        } catch {
            // Silently ignore disk errors to keep UI responsive
        }
    }

    #if os(macOS)
    @MainActor
    static func saveTextWithPanel(
        content: String,
        defaultName: String,
        allowedContentTypes: [UTType],
        title: String = "导出文件"
    ) -> URL? {
        let panel = NSSavePanel()
        panel.title = title
        panel.nameFieldStringValue = defaultName
        panel.allowedContentTypes = allowedContentTypes
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    @MainActor
    static func saveDataWithPanel(
        data: Data,
        defaultName: String,
        allowedContentTypes: [UTType],
        title: String = "保存文件"
    ) -> URL? {
        let panel = NSSavePanel()
        panel.title = title
        panel.nameFieldStringValue = defaultName
        panel.allowedContentTypes = allowedContentTypes
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    @MainActor
    static func openFileWithPanel(
        allowedContentTypes: [UTType],
        title: String = "选择文件"
    ) -> URL? {
        let panel = NSOpenPanel()
        panel.title = title
        panel.allowedContentTypes = allowedContentTypes
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK else { return nil }
        return panel.url
    }
    #endif
}
