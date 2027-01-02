import Foundation
import AppIntents

/// Routes system AppIntents actions into the live @MainActor AppStore (or queues them during cold launch).
@MainActor
final class FountypeIntentRouter {
    static let shared = FountypeIntentRouter()

    enum PendingAction {
        case startEbbinghausReview
        case openDictionary(String)
        case practiceWordId(String)
    }

    private weak var store: AppStore?
    private var pending: PendingAction?

    func attach(_ store: AppStore) {
        self.store = store
        if let action = pending {
            pending = nil
            execute(action, on: store)
        }
    }

    func dispatch(_ action: PendingAction) {
        if let store {
            execute(action, on: store)
        } else {
            pending = action
        }
    }

    private func execute(_ action: PendingAction, on store: AppStore) {
        switch action {
        case .startEbbinghausReview:
            store.startEbbinghausReview()
        case .openDictionary(let dictId):
            Task { await store.loadDictionary(dictId: dictId, switchToPractice: true) }
        case .practiceWordId(let wordId):
            if let hit = store.notebook.first(where: { $0.id == wordId }) {
                store.practiceSingleWord(hit.toWordItem())
            } else {
                store.activeSection = .library
            }
        }
    }
}

/// AppIntent 1: Start today's Ebbinghaus spaced-repetition review in Fountype.
struct StartEbbinghausReviewIntent: AppIntent {
    static var title: LocalizedStringResource = "开始今日艾宾浩斯复习"
    static var description = IntentDescription("打开 Fountype 思涌并按艾宾浩斯遗忘曲线优先级开始今日到期复习。")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        FountypeIntentRouter.shared.dispatch(.startEbbinghausReview)
        let state = PersistenceStore.shared.load()
        let dueCount = RetentionEngine.dueReviewQueue(from: state.notebook).count
        if dueCount > 0 {
            return .result(dialog: "已打开 Fountype 思涌，载入今日到期的 \(dueCount) 个复习词。")
        }
        return .result(dialog: "已打开 Fountype 思涌，今日到期复习已清空，可继续巩固生词。")
    }
}

/// AppIntent 2: Query study progress & due count headlessly via Shortcuts / Siri.
struct CheckReviewSummaryIntent: AppIntent {
    static var title: LocalizedStringResource = "查询 Fountype 今日复习进度"
    static var description = IntentDescription("无需打开窗口，快速查询今日艾宾浩斯到期词数、连续打卡天数与真掌握词数。")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog & ReturnsValue<String> {
        let state = PersistenceStore.shared.load()
        let dueCount = RetentionEngine.dueReviewQueue(from: state.notebook).count
        let streak = RetentionEngine.computeStreakSummary(checkIns: state.checkIns).currentStreak
        let verified = state.notebook.filter(\.verifiedMastered).count
        let summary = "Fountype 思涌：今日到期复习 \(dueCount) 词，真掌握 \(verified) 词，已连续打卡 \(streak) 天，累计拼写 \(state.totalPracticed) 词。"
        return .result(value: summary, dialog: IntentDialog(stringLiteral: summary))
    }
}

/// AppIntent 3: Open a specific offline dictionary directly in Fountype.
enum DictionaryChoice: String, AppEnum {
    case shenzhenPrimary = "shenzhen_primary"
    case pepPrimary = "pep_primary"
    case pepJunior = "pep_junior"
    case pepSenior = "pep_senior"
    case coder = "coder"
    case cet4 = "cet4"
    case cet6 = "cet6"
    case ielts = "ielts"
    case toefl = "toefl"
    case kaoyan = "kaoyan"
    case oxford5000 = "oxford5000"

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "离线词库"

    static var caseDisplayRepresentations: [DictionaryChoice: DisplayRepresentation] = [
        .shenzhenPrimary: "沪教牛津版小学 1–6 年级",
        .pepPrimary: "人教版 PEP 小学 3–6 年级",
        .pepJunior: "人教版初中 7–9 年级",
        .pepSenior: "人教版高中 必修+选修",
        .coder: "程序员与计算机专业英语",
        .cet4: "CET-4 大学英语四级",
        .cet6: "CET-6 大学英语六级",
        .ielts: "IELTS 雅思核心词汇",
        .toefl: "TOEFL 托福学术词汇",
        .kaoyan: "考研英语 2024 核心词汇",
        .oxford5000: "Oxford 5000 核心词库",
    ]
}

struct OpenFountypeDictionaryIntent: AppIntent {
    static var title: LocalizedStringResource = "打开指定离线词库练习"
    static var description = IntentDescription("在 Fountype 思涌中直接载入指定内置离线词库并开始盲打练习。")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "词库")
    var dictionary: DictionaryChoice

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        FountypeIntentRouter.shared.dispatch(.openDictionary(dictionary.rawValue))
        return .result(dialog: "已在 Fountype 思涌载入所选离线词库。")
    }
}

struct FountypeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartEbbinghausReviewIntent(),
            phrases: [
                "用 \(.applicationName) 开始今日复习",
                "在 \(.applicationName) 复习英语单词",
                "Start review in \(.applicationName)"
            ],
            shortTitle: "今日艾宾浩斯复习",
            systemImageName: "brain.head.profile"
        )
        AppShortcut(
            intent: CheckReviewSummaryIntent(),
            phrases: [
                "查看 \(.applicationName) 复习进度",
                "我在 \(.applicationName) 今天还有多少词要复习",
                "Check progress in \(.applicationName)"
            ],
            shortTitle: "查看复习进度",
            systemImageName: "chart.xyaxis.line"
        )
    }
}
