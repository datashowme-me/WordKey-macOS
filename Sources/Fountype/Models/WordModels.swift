import Foundation

enum AppSection: String, CaseIterable, Codable, Identifiable {
    case practice
    case library
    case extractor
    case report

    var id: String { rawValue }

    var title: String {
        switch self {
        case .practice: return "专注练习"
        case .library: return "词库与生词"
        case .extractor: return "文章提词"
        case .report: return "掌握度战报"
        }
    }

    var systemImage: String {
        switch self {
        case .practice: return "keyboard"
        case .library: return "books.vertical"
        case .extractor: return "doc.text.magnifyingglass"
        case .report: return "chart.xyaxis.line"
        }
    }
}

enum PracticeMode: String, CaseIterable, Codable, Identifiable {
    case copy
    case recall
    case dictation
    case context
    case exam

    var id: String { rawValue }

    var label: String {
        switch self {
        case .copy: return "跟打"
        case .recall: return "默写"
        case .dictation: return "听写"
        case .context: return "语境填空"
        case .exam: return "独立测试"
        }
    }

    var subtitle: String {
        switch self {
        case .copy: return "显字跟打 · 熟悉拼写与指法"
        case .recall: return "看释义默写 · 隐藏原词拼写"
        case .dictation: return "纯听音拼写 · 强化听觉编码"
        case .context: return "例句挖空 · 结合语境主动回忆"
        case .exam: return "无提示测验 · 检验真实掌握度"
        }
    }

    var isIndependent: Bool {
        self != .copy
    }

    var hidesWord: Bool {
        self != .copy
    }
}

enum AccentType: String, CaseIterable, Codable, Identifiable {
    case us
    case uk

    var id: String { rawValue }

    var label: String {
        switch self {
        case .us: return "美音 AmE"
        case .uk: return "英音 BrE"
        }
    }

    var shortLabel: String {
        switch self {
        case .us: return "美"
        case .uk: return "英"
        }
    }
}

enum KeySoundProfile: String, CaseIterable, Codable, Identifiable {
    case tactileBrown = "tactile-brown"
    case mahjongStone = "mahjong-stone"
    case deepLinear = "deep-linear"
    case electrostatic = "electrostatic"
    case crispBlue = "crisp-blue"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .tactileBrown: return "温润茶轴"
        case .mahjongStone: return "石子麻将音"
        case .deepLinear: return "沉稳线性轴"
        case .electrostatic: return "柔弹静电容"
        case .crispBlue: return "清脆段落轴"
        }
    }

    var subtitle: String {
        switch self {
        case .tactileBrown: return "均衡微段落（推荐）"
        case .mahjongStone: return "饱满清润敲击感"
        case .deepLinear: return "低沉厚重闷响"
        case .electrostatic: return "温润雨滴手感"
        case .crispBlue: return "清脆机械打字机"
        }
    }

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        switch raw {
        case "tactile-brown", "cherry-mx-browns": self = .tactileBrown
        case "mahjong-stone", "holy-pandas": self = .mahjongStone
        case "deep-linear", "gateron-black-inks": self = .deepLinear
        case "electrostatic", "topre": self = .electrostatic
        case "crisp-blue", "cherry-mx-blues": self = .crispBlue
        default: self = .tactileBrown
        }
    }
}

enum WordOrderMode: String, CaseIterable, Codable, Identifiable {
    case `default`
    case az
    case za
    case lengthAsc = "length_asc"
    case lengthDesc = "length_desc"
    case shuffle

    var id: String { rawValue }

    var label: String {
        switch self {
        case .default: return "词库原序"
        case .az: return "字母 A → Z"
        case .za: return "字母 Z → A"
        case .lengthAsc: return "词长由短到长"
        case .lengthDesc: return "词长由长到短"
        case .shuffle: return "随机乱序"
        }
    }
}

enum WordFontStyle: String, CaseIterable, Codable, Identifiable {
    case serif
    case humanist
    case rounded
    case mono

    var id: String { rawValue }

    var label: String {
        switch self {
        case .serif: return "典雅衬线 (Serif)"
        case .humanist: return "清晰无衬线 (Sans)"
        case .rounded: return "柔和圆体 (Rounded)"
        case .mono: return "等宽打字机 (Mono)"
        }
    }
}

enum WorkspaceProfile: String, CaseIterable, Codable, Identifiable {
    case focus
    case guided

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus: return "专注盲打"
        case .guided: return "引导学习"
        }
    }

    var subtitle: String {
        switch self {
        case .focus: return "成人与极简模式"
        case .guided: return "学生与启蒙模式"
        }
    }

    var description: String {
        switch self {
        case .focus: return "零干扰纸感/墨岩画布、克制单色键盘、全局 ⌘K 命令面板与高效快捷键。"
        case .guided: return "柔和马卡龙十指分区键盘、按键浮标引导、星标打卡鼓励与音节辅助阅读。"
        }
    }

    var symbol: String {
        switch self {
        case .focus: return "keyboard"
        case .guided: return "book.pages"
        }
    }
}

enum AppThemePreference: String, CaseIterable, Codable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "暖纸浅色"
        case .dark: return "深墨暗色"
        }
    }
}

enum AIProviderType: String, CaseIterable, Codable, Identifiable {
    case none
    case deepseek
    case openai
    case gemini
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: return "停用"
        case .deepseek: return "DeepSeek"
        case .openai: return "OpenAI 兼容"
        case .gemini: return "Google Gemini"
        case .custom: return "自定义网关"
        }
    }

    var defaultBaseUrl: String {
        switch self {
        case .none: return ""
        case .deepseek: return "https://api.deepseek.com/v1/chat/completions"
        case .openai: return "https://api.openai.com/v1/chat/completions"
        case .gemini: return "https://generativelanguage.googleapis.com/v1beta"
        case .custom: return "https://your-endpoint.example/v1/chat/completions"
        }
    }

    var defaultModel: String {
        switch self {
        case .none: return ""
        case .deepseek: return "deepseek-chat"
        case .openai: return "gpt-4o-mini"
        case .gemini: return "gemini-2.5-flash"
        case .custom: return "custom-model"
        }
    }
}

struct ByokAiConfig: Codable, Equatable {
    var enabled: Bool = false
    var provider: AIProviderType = .deepseek
    var baseUrl: String = "https://api.deepseek.com/v1/chat/completions"
    var model: String = "deepseek-chat"
    var apiKey: String = ""
}

struct AppSettings: Codable, Equatable {
    var workspaceProfile: WorkspaceProfile = .focus
    var hasCompletedOnboarding: Bool = false
    var accent: AccentType = .us
    var dictationMode: Bool = false
    var autoPlayAudio: Bool = true
    var audioRate: Double = 1.0
    var audioRepeat: Int = 1
    var keySound: Bool = true
    var keySoundProfile: KeySoundProfile = .tactileBrown
    var fingerHints: Bool = true
    var showMeaning: Bool = true
    var showPhonetic: Bool = true
    var theme: AppThemePreference = .light
    var taskSize: Int = 12
    var wordOrder: WordOrderMode = .default
    var wordFont: WordFontStyle = .serif
    var useOnDeviceAI: Bool = true
    var allowExternalAIInGuidedMode: Bool = false
    var byokAi: ByokAiConfig = ByokAiConfig()

    enum CodingKeys: String, CodingKey {
        case workspaceProfile, hasCompletedOnboarding, accent, dictationMode, autoPlayAudio
        case audioRate, audioRepeat, keySound, keySoundProfile
        case fingerHints, showMeaning, showPhonetic, theme, taskSize, wordOrder, wordFont
        case useOnDeviceAI, allowExternalAIInGuidedMode, byokAi
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        workspaceProfile = try c.decodeIfPresent(WorkspaceProfile.self, forKey: .workspaceProfile) ?? .focus
        hasCompletedOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? false
        accent = try c.decodeIfPresent(AccentType.self, forKey: .accent) ?? .us
        dictationMode = try c.decodeIfPresent(Bool.self, forKey: .dictationMode) ?? false
        autoPlayAudio = try c.decodeIfPresent(Bool.self, forKey: .autoPlayAudio) ?? true
        audioRate = try c.decodeIfPresent(Double.self, forKey: .audioRate) ?? 1.0
        audioRepeat = try c.decodeIfPresent(Int.self, forKey: .audioRepeat) ?? 1
        keySound = try c.decodeIfPresent(Bool.self, forKey: .keySound) ?? true
        keySoundProfile = try c.decodeIfPresent(KeySoundProfile.self, forKey: .keySoundProfile) ?? .tactileBrown
        fingerHints = try c.decodeIfPresent(Bool.self, forKey: .fingerHints) ?? true
        showMeaning = try c.decodeIfPresent(Bool.self, forKey: .showMeaning) ?? true
        showPhonetic = try c.decodeIfPresent(Bool.self, forKey: .showPhonetic) ?? true
        theme = try c.decodeIfPresent(AppThemePreference.self, forKey: .theme) ?? .light
        taskSize = try c.decodeIfPresent(Int.self, forKey: .taskSize) ?? 12
        wordOrder = try c.decodeIfPresent(WordOrderMode.self, forKey: .wordOrder) ?? .default
        wordFont = try c.decodeIfPresent(WordFontStyle.self, forKey: .wordFont) ?? .serif
        useOnDeviceAI = try c.decodeIfPresent(Bool.self, forKey: .useOnDeviceAI) ?? true
        allowExternalAIInGuidedMode = try c.decodeIfPresent(Bool.self, forKey: .allowExternalAIInGuidedMode) ?? false
        byokAi = try c.decodeIfPresent(ByokAiConfig.self, forKey: .byokAi) ?? ByokAiConfig()
    }
}

struct WordItem: Codable, Identifiable, Equatable, Hashable {
    var id: String
    var word: String
    var syllables: String?
    var phoneticAmE: String
    var phoneticBrE: String
    var pos: String
    var meaning: String
    var sentence: String
    var sentenceTranslation: String?
    var passageTitle: String?
    var passage: String?
    var passageTranslation: String?
    var aiContextNote: String?
    var sourceTitle: String?
    var sourceUrl: String?
    var difficulty: String?
    var frequency: Int?

    func phonetic(for accent: AccentType) -> String {
        switch accent {
        case .us:
            return phoneticAmE.isEmpty ? phoneticBrE : phoneticAmE
        case .uk:
            return phoneticBrE.isEmpty ? phoneticAmE : phoneticBrE
        }
    }
}

struct WordContextRecord: Codable, Identifiable, Equatable, Hashable {
    var id: String
    var surfaceForm: String
    var sentence: String
    var sentenceTranslation: String?
    var meaning: String?
    var sourceTitle: String?
    var sourceUrl: String?
    var capturedAt: Double
}

struct NotebookWordItem: Codable, Identifiable, Equatable, Hashable {
    var id: String
    var word: String
    var syllables: String?
    var phoneticAmE: String
    var phoneticBrE: String
    var pos: String
    var meaning: String
    var sentence: String
    var sentenceTranslation: String?
    var passageTitle: String?
    var passage: String?
    var passageTranslation: String?
    var aiContextNote: String?
    var sourceTitle: String?
    var sourceUrl: String?
    var difficulty: String?
    var frequency: Int?

    var lemma: String
    var surfaceForms: [String]
    var contexts: [WordContextRecord]
    var tags: [String]
    var mistakeCount: Int
    var correctStreak: Int
    var isFavorite: Bool
    var addedAt: Double
    var lastPracticedAt: Double?
    var isMastered: Bool
    var verifiedMastered: Bool
    var firstIndependentPassAt: Double?
    var lastIndependentPassAt: Double?
    var reviewStage: Int
    var nextReviewAt: Double?
    var lastReviewedAt: Double?

    func toWordItem() -> WordItem {
        WordItem(
            id: id,
            word: word,
            syllables: syllables,
            phoneticAmE: phoneticAmE,
            phoneticBrE: phoneticBrE,
            pos: pos,
            meaning: meaning,
            sentence: sentence,
            sentenceTranslation: sentenceTranslation,
            passageTitle: passageTitle,
            passage: passage,
            passageTranslation: passageTranslation,
            aiContextNote: aiContextNote,
            sourceTitle: sourceTitle,
            sourceUrl: sourceUrl,
            difficulty: difficulty,
            frequency: frequency
        )
    }
}

struct ReviewEvent: Codable, Identifiable, Equatable {
    var id: String
    var wordId: String
    var word: String
    var lemma: String
    var profileId: String
    var sourceTitle: String?
    var mode: PracticeMode
    var firstAttemptCorrect: Bool
    var hintCount: Int
    var errorCount: Int
    var durationMs: Int
    var previousExposureAt: Double?
    var reviewedAt: Double
}

struct DailyCheckInRecord: Codable, Equatable {
    var date: String
    var wordsPracticed: Int
    var reviewCleared: Int
    var correctKeystrokes: Int
    var totalKeystrokes: Int
    var elapsedSeconds: Int
    var maxStreak: Int
    var mistakeWords: [String: Int]

    var accuracy: Int {
        guard totalKeystrokes > 0 else { return 100 }
        return Int(round(Double(correctKeystrokes) / Double(totalKeystrokes) * 100.0))
    }
}

struct LearnerProfile: Codable, Equatable {
    var studentName: String = ""
    var gradeLabel: String = ""
    var parentNote: String = ""
    var reportTheme: String = "light"
}

struct BadgeItem: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var desc: String
    var symbol: String
    var unlocked: Bool
}

struct TaskProgressPoint: Codable, Identifiable, Equatable {
    var id: String { "\(index)-\(word)" }
    var index: Int
    var word: String
    var cumulativeAccuracy: Int
    var wordAccuracy: Int
    var wpm: Int
    var mistakes: Int
}

struct TypingStats: Equatable {
    var elapsedSeconds: Int = 0
    var totalKeystrokes: Int = 0
    var correctKeystrokes: Int = 0
    var wrongKeystrokes: Int = 0
    var correctWords: Int = 0
    var wrongWords: Int = 0
    var wpm: Int = 0
    var accuracy: Int = 100
    var streak: Int = 0
    var maxStreak: Int = 0
}

struct DictionaryMeta: Identifiable, Equatable {
    var id: String
    var title: String
    var shortTitle: String
    var category: String
    var filename: String
    var wordCountApprox: Int
    var sizeLabel: String
    var description: String
}

struct SampleWebArticle: Identifiable, Equatable {
    var id: String
    var domain: String
    var url: String
    var category: String
    var title: String
    var subtitle: String
    var readTime: String
    var paragraphs: [String]
}

enum BackupImportMode: String, CaseIterable, Identifiable {
    case merge
    case overwrite

    var id: String { rawValue }

    var label: String {
        switch self {
        case .merge: return "智能合并（保留双方记录）"
        case .overwrite: return "完整覆盖（替换为备份内容）"
        }
    }
}

struct WordKeyBackupPayload: Codable {
    var settings: AppSettings?
    var notebook: [NotebookWordItem]
    var reviewEvents: [ReviewEvent]?
    var checkIns: [String: DailyCheckInRecord]
    var badges: [BadgeItem]
    var history: [TaskProgressPoint]
    var totalPracticed: Int
    var learnerProfile: LearnerProfile
}

struct WordKeyBackupFile: Codable {
    var app: String = "wordkey"
    var schemaVersion: Int = 3
    var exportedAt: String
    var payload: WordKeyBackupPayload
}
