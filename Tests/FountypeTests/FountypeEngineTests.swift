import Foundation
import Testing
@testable import Fountype

@Suite("Fountype Core Engine Tests")
struct FountypeEngineTests {

    // MARK: - MasteryEngine Tests

    @Test("Lemma normalization handles irregulars, inflections, and preserves derivational nouns")
    func lemmaNormalization() {
        #expect(MasteryEngine.normalizeLemma("went") == "go")
        #expect(MasteryEngine.normalizeLemma("children") == "child")
        #expect(MasteryEngine.normalizeLemma("studies") == "study")
        #expect(MasteryEngine.normalizeLemma("applied") == "apply")
        #expect(MasteryEngine.normalizeLemma("planning") == "plan")
        #expect(MasteryEngine.normalizeLemma("achieving") == "achieve")
        #expect(MasteryEngine.normalizeLemma("developed") == "develop")
        // Derivational forms stay distinct lemmas
        #expect(MasteryEngine.normalizeLemma("development") == "development")
        #expect(MasteryEngine.normalizeLemma("environment") == "environment")
        // Invariant words are never stripped
        #expect(MasteryEngine.normalizeLemma("analysis") == "analysis")
        #expect(MasteryEngine.normalizeLemma("business") == "business")
    }

    @Test("Context cloze masks target word inflections cleanly")
    func contextClozeMasking() {
        let item = WordItem(
            id: "w1",
            word: "resilient",
            phoneticAmE: "[rɪˈzɪliənt]",
            phoneticBrE: "[rɪˈzɪliənt]",
            pos: "adj.",
            meaning: "稳健的",
            sentence: "Teams build resilient systems under constraints."
        )
        let clozed = MasteryEngine.buildContextCloze(word: item)
        #expect(clozed != nil)
        #expect(clozed?.contains("resilient") == false)
        #expect(clozed?.contains("[_________]") == true)
    }

    @Test("Anki TSV export strips tabs/newlines and includes fountype tag")
    func ankiTsvExport() {
        let nb = NotebookWordItem(
            id: "n1", word: "tactile", phoneticAmE: "[ˈtæktl]", phoneticBrE: "",
            pos: "adj.", meaning: "触觉的", sentence: "Tactile feedback matters.",
            lemma: "tactile", surfaceForms: ["tactile"], contexts: [], tags: ["core"],
            mistakeCount: 1, correctStreak: 2, isFavorite: true, addedAt: 1000,
            isMastered: false, verifiedMastered: false, reviewStage: 2, nextReviewAt: 2000
        )
        let tsv = MasteryEngine.buildAnkiTSV(notebook: [nb])
        #expect(tsv.contains("#separator:tab"))
        #expect(tsv.contains("tactile\t[ˈtæktl]\tadj. 触觉的\tTactile feedback matters.\tfountype core"))
    }

    // MARK: - RetentionEngine Tests

    @Test("Ebbinghaus due queue prioritizes overdue words and higher mistake counts")
    func ebbinghausDueQueue() {
        let now = Date()
        let yesterdayMs = RetentionEngine.addLocalDaysMs(from: now, days: -1)
        let todayMs = RetentionEngine.startOfLocalDayMs(for: now)
        let tomorrowMs = RetentionEngine.addLocalDaysMs(from: now, days: 1)

        let overdue = makeNotebookWord("alpha", stage: 1, mistakes: 1, nextReviewAt: yesterdayMs)
        let dueTodayHighMistake = makeNotebookWord("beta", stage: 0, mistakes: 5, nextReviewAt: todayMs)
        let dueTodayLowMistake = makeNotebookWord("gamma", stage: 0, mistakes: 1, nextReviewAt: todayMs)
        let future = makeNotebookWord("delta", stage: 3, mistakes: 0, nextReviewAt: tomorrowMs)
        let mastered = makeNotebookWord("epsilon", stage: 6, mistakes: 0, nextReviewAt: nil, mastered: true)

        let queue = RetentionEngine.dueReviewQueue(from: [future, dueTodayLowMistake, mastered, overdue, dueTodayHighMistake], now: now)
        #expect(queue.map(\.word) == ["alpha", "beta", "gamma"])

        let overdueInfo = RetentionEngine.scheduleInfo(for: overdue, now: now)
        #expect(overdueInfo.isOverdue == true)
        #expect(overdueInfo.label == "逾期 1 天")

        let masteredInfo = RetentionEngine.scheduleInfo(for: mastered, now: now)
        #expect(masteredInfo.isMastered == true)
    }

    @Test("Backup builder strips BYOK API key and smart merge preserves higher mastery")
    func backupSanitizationAndMerge() {
        var settings = AppSettings()
        settings.byokAi.apiKey = "sk-secret-do-not-export"

        let currentWord = makeNotebookWord("resilient", stage: 2, mistakes: 2, nextReviewAt: 1000)
        var incomingWord = makeNotebookWord("resilient", stage: 5, mistakes: 1, nextReviewAt: 5000)
        incomingWord.tags = ["exam"]
        incomingWord.verifiedMastered = true

        let payloadA = WordKeyBackupPayload(
            settings: settings,
            notebook: [currentWord],
            reviewEvents: [],
            checkIns: [:],
            badges: OfficialCatalog.defaultBadges,
            history: [],
            totalPracticed: 10,
            learnerProfile: LearnerProfile(studentName: "Alex", gradeLabel: "", parentNote: "", reportTheme: "light")
        )
        let backup = RetentionEngine.buildBackupFile(payload: payloadA)
        #expect(backup.app == "fountype")
        #expect(backup.payload.settings?.byokAi.apiKey == "")

        let payloadB = WordKeyBackupPayload(
            settings: nil,
            notebook: [incomingWord],
            reviewEvents: [],
            checkIns: [:],
            badges: OfficialCatalog.defaultBadges,
            history: [],
            totalPracticed: 25,
            learnerProfile: LearnerProfile()
        )
        let merged = RetentionEngine.mergeBackup(current: payloadA, incoming: payloadB)
        #expect(merged.totalPracticed == 25)
        #expect(merged.notebook.count == 1)
        #expect(merged.notebook[0].reviewStage == 5)
        #expect(merged.notebook[0].mistakeCount == 2)
        #expect(merged.notebook[0].verifiedMastered == true)
        #expect(merged.notebook[0].tags.contains("exam"))
    }

    // MARK: - DictionaryEngine & FingerMap Tests

    @Test("Article vocabulary extractor filters stop words and ranks occurrences")
    func articleVocabularyExtractor() {
        let article = """
        Resilient architecture enables seamless workflows. \
        When resilient systems prioritize deterministic performance, users enjoy tactile speed.
        """
        let result = DictionaryEngine.shared.extractVocabulary(from: article, maxWords: 20, minLength: 5)
        #expect(result.totalTokens > 10)
        #expect(result.words.contains(where: { $0.word == "resilient" && $0.frequency == 2 }))
        #expect(result.words.contains(where: { $0.word == "architecture" }))
        #expect(!result.words.contains(where: { $0.word == "when" }))
    }

    @Test("FingerMap resolves home keys and directional motions accurately")
    func fingerMapGuidance() {
        let homeF = FingerMap.guidance(for: "f")
        #expect(homeF?.finger == FingerMap.leftIndex)
        #expect(homeF?.motion == .tap)

        let keyN = FingerMap.guidance(for: "n")
        #expect(keyN?.finger == FingerMap.rightIndex)
        #expect(keyN?.homeKey == "j")
        #expect(keyN?.motion == .down)

        let keyG = FingerMap.guidance(for: "g")
        #expect(keyG?.homeKey == "f")
        #expect(keyG?.motion == .right)
    }

    // MARK: - WWDC26 P1-4 / P1-5 Tests (Spotlight, FoundationModels Fallback, Child Safety)

    @Test("SpotlightIndexer builds searchable item and round-trips unique identifier")
    func spotlightIdentifierAndItem() {
        let nb = makeNotebookWord("ephemeral", stage: 3, mistakes: 0, nextReviewAt: nil)
        let uid = SpotlightIndexer.uniqueIdentifier(for: nb.id)
        #expect(SpotlightIndexer.extractWordId(from: uid) == nb.id)
        #expect(SpotlightIndexer.extractWordId(from: "other:id") == nil)

        let item = SpotlightIndexer.shared.makeSearchableItem(for: nb)
        #expect(item.domainIdentifier == SpotlightIndexer.domainIdentifier)
        #expect(item.attributeSet.title == "ephemeral")
    }

    @Test("Guided mode defaults to blocking external BYOK AI for child safety")
    func guidedModeChildSafetyDefaults() {
        let defaults = AppSettings()
        #expect(defaults.useOnDeviceAI == true)
        #expect(defaults.allowExternalAIInGuidedMode == false)

        let parsed = DictionaryEngine.parseAiJson(
            "```json\n{\"meaning\":\"短暂的\",\"contextNote\":\"强调转瞬即逝的体验\"}\n```",
            fallback: "fallback"
        )
        #expect(parsed.meaning == "短暂的")
        #expect(parsed.contextNote == "强调转瞬即逝的体验")
    }

    @Test("OnDeviceIntelligence reports valid availability status without crashing")
    func onDeviceStatusCheck() {
        let status = OnDeviceIntelligence.shared.currentStatus()
        #expect(!status.label.isEmpty)
    }

    private func makeNotebookWord(
        _ word: String,
        stage: Int,
        mistakes: Int,
        nextReviewAt: Double?,
        mastered: Bool = false
    ) -> NotebookWordItem {
        NotebookWordItem(
            id: "nb-\(word)",
            word: word,
            phoneticAmE: "",
            phoneticBrE: "",
            pos: "n.",
            meaning: "释义",
            sentence: "",
            lemma: word.lowercased(),
            surfaceForms: [word],
            contexts: [],
            tags: [],
            mistakeCount: mistakes,
            correctStreak: 0,
            isFavorite: true,
            addedAt: 1000,
            isMastered: mastered,
            verifiedMastered: false,
            reviewStage: stage,
            nextReviewAt: nextReviewAt
        )
    }
}
