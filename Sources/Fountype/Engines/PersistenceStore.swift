import Foundation
import AppKit
import UniformTypeIdentifiers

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
}

final class PersistenceStore {
    static let shared = PersistenceStore()

    let appSupportDirectory: URL
    private let stateFileURL: URL
    private let legacyStateFileURL: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        self.appSupportDirectory = base.appendingPathComponent("Fountype", isDirectory: true)
        self.stateFileURL = appSupportDirectory.appendingPathComponent("state.json")
        self.legacyStateFileURL = base.appendingPathComponent("WordKey/state.json")
        try? FileManager.default.createDirectory(at: appSupportDirectory, withIntermediateDirectories: true)
    }

    func load() -> PersistedState {
        let sourceURL = FileManager.default.fileExists(atPath: stateFileURL.path) ? stateFileURL : legacyStateFileURL
        guard let data = try? Data(contentsOf: sourceURL),
              var decoded = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            return PersistedState()
        }
        // Reconcile badges with latest catalog definitions
        let unlocked = Set(decoded.badges.filter { $0.unlocked }.map { $0.id })
        decoded.badges = OfficialCatalog.defaultBadges.map { def in
            var copy = def
            copy.unlocked = unlocked.contains(def.id)
            return copy
        }
        return decoded
    }

    func save(_ state: PersistedState) {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(state)
            try data.write(to: stateFileURL, options: .atomic)
        } catch {
            // Silently ignore disk errors to keep UI responsive
        }
    }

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
}
