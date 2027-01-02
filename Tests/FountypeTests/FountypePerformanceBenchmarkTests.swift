import Foundation
import Testing
@testable import Fountype

/// Release-mode performance benchmark suite.
/// Run via `./scripts/benchmark.sh` (sets FOUNTYPE_BENCHMARK=1 and compiles with `-c release`).
@Suite("Fountype Performance Benchmarks", .serialized)
struct FountypePerformanceBenchmarks {

    private static var isEnabled: Bool {
        ProcessInfo.processInfo.environment["FOUNTYPE_BENCHMARK"] == "1"
    }

    private func measureMs(_ block: () throws -> Void) rethrows -> Double {
        let start = DispatchTime.now().uptimeNanoseconds
        try block()
        let end = DispatchTime.now().uptimeNanoseconds
        return Double(end - start) / 1_000_000.0
    }

    private func makeSyntheticData(notebookCount: Int, reviewEventCount: Int) -> ([NotebookWordItem], [ReviewEvent], [String: DailyCheckInRecord]) {
        let now = Date()
        let nowMs = now.timeIntervalSince1970 * 1000
        let todayStart = RetentionEngine.startOfLocalDayMs(for: now)
        let dictIds = OfficialCatalog.dictionaries.map(\.id)

        var notebook: [NotebookWordItem] = []
        notebook.reserveCapacity(notebookCount)
        for i in 0..<notebookCount {
            let dictId = dictIds[i % dictIds.count]
            let word = "word\(i)alpha"
            let stage = i % 7
            let isMastered = stage >= 6
            let nextReview: Double? = isMastered ? nil : (i % 3 == 0 ? todayStart - 86_400_000 : todayStart + 86_400_000 * Double((i % 5)))
            notebook.append(NotebookWordItem(
                id: "\(dictId)-\(i)",
                word: word,
                phoneticAmE: "[wɜːrd]",
                phoneticBrE: "[wɜːd]",
                pos: "n.",
                meaning: "测试词义 \(i)",
                sentence: "This is a synthetic benchmark sentence containing \(word) for stress testing.",
                sourceTitle: OfficialCatalog.dictionaries[i % dictIds.count].shortTitle,
                difficulty: "medium",
                frequency: 1,
                lemma: word,
                surfaceForms: [word],
                contexts: [],
                tags: i % 4 == 0 ? ["cet4", "core"] : ["ielts"],
                mistakeCount: i % 6,
                correctStreak: i % 4,
                isFavorite: i % 5 == 0,
                addedAt: nowMs - Double(i % 30) * 86_400_000,
                lastPracticedAt: nowMs - Double(i % 10) * 3_600_000,
                isMastered: isMastered,
                verifiedMastered: isMastered,
                firstIndependentPassAt: isMastered ? nowMs - 8 * 86_400_000 : nil,
                lastIndependentPassAt: isMastered ? nowMs - 86_400_000 : nil,
                reviewStage: stage,
                nextReviewAt: nextReview,
                lastReviewedAt: nil
            ))
        }

        var events: [ReviewEvent] = []
        events.reserveCapacity(reviewEventCount)
        for i in 0..<reviewEventCount {
            let dictId = dictIds[i % dictIds.count]
            let word = "word\(i % max(1, notebookCount))alpha"
            let ts = nowMs - Double(i % 14) * 86_400_000 - Double(i % 1000) * 1000
            events.append(ReviewEvent(
                id: "ev-\(i)",
                wordId: "\(dictId)-\(i % max(1, notebookCount))",
                word: word,
                lemma: word,
                profileId: "bench",
                sourceTitle: "Bench",
                mode: i % 2 == 0 ? .recall : .copy,
                firstAttemptCorrect: i % 4 != 0,
                hintCount: i % 5 == 0 ? 1 : 0,
                errorCount: i % 4 == 0 ? 1 : 0,
                durationMs: 1200 + (i % 800),
                previousExposureAt: ts - 86_400_000,
                reviewedAt: ts
            ))
        }

        var checkIns: [String: DailyCheckInRecord] = [:]
        for dayOffset in 0..<14 {
            let dayDate = Calendar.current.date(byAdding: .day, value: -dayOffset, to: now) ?? now
            let key = RetentionEngine.localDateKey(for: dayDate)
            checkIns[key] = DailyCheckInRecord(
                date: key,
                wordsPracticed: 45 + dayOffset,
                reviewCleared: 12,
                correctKeystrokes: 300,
                totalKeystrokes: 320,
                elapsedSeconds: 600,
                maxStreak: 18,
                mistakeWords: ["resilient": 2, "architecture": 1]
            )
        }
        return (notebook, events, checkIns)
    }

    @Test("Run full Release performance benchmark suite")
    @MainActor
    func runBenchmarks() async throws {
        guard Self.isEnabled else { return }

        print("\n==================== FOUNTYPE PERFORMANCE BENCHMARK ====================")

        // 1. Cold load general_5000.json (5,000-word MIT ECDICT core deck)
        let oxStart = DispatchTime.now().uptimeNanoseconds
        let oxResult = try await DictionaryEngine.shared.loadOfficialDictionary(dictId: "general_5000")
        let oxColdMs = Double(DispatchTime.now().uptimeNanoseconds - oxStart) / 1_000_000.0
        let oxWarmStart = DispatchTime.now().uptimeNanoseconds
        _ = try await DictionaryEngine.shared.loadOfficialDictionary(dictId: "general_5000")
        let oxWarmMs = Double(DispatchTime.now().uptimeNanoseconds - oxWarmStart) / 1_000_000.0
        print(String(format: "[1] General5000 (%d words) cold: %.2f ms | warm cache: %.3f ms", oxResult.words.count, oxColdMs, oxWarmMs))

        // 2. Cold load all remaining official dictionaries
        let allStart = DispatchTime.now().uptimeNanoseconds
        var totalWordsLoaded = oxResult.words.count
        for meta in OfficialCatalog.dictionaries where meta.id != "general_5000" {
            let res = try await DictionaryEngine.shared.loadOfficialDictionary(dictId: meta.id)
            totalWordsLoaded += res.words.count
        }
        let remainingMs = Double(DispatchTime.now().uptimeNanoseconds - allStart) / 1_000_000.0
        let allMs = oxColdMs + remainingMs
        let deckCount = OfficialCatalog.dictionaries.count
        print(String(format: "[2] All %d MIT offline dicts (%d words total) cold: %.2f ms (avg %.2f ms/dict)", deckCount, totalWordsLoaded, allMs, allMs / Double(deckCount)))

        // Prepare AppStore with 5,000 words + heavy synthetic user history
        let store = AppStore()
        store.settings.keySound = false
        store.settings.autoPlayAudio = false
        store.words = oxResult.words
        store.activeDictId = "general_5000"
        let (nb, events, checkIns) = makeSyntheticData(notebookCount: 2000, reviewEventCount: 5000)
        store.notebook = nb
        store.reviewEvents = events
        store.checkIns = checkIns

        // 3. Keystroke hot-path stress under A-Z sorted 5,000-word deck (200 keystrokes + simulated SwiftUI view reads)
        store.settings.wordOrder = .az
        store.globalIndex = 0
        var azKeyTimes: [Double] = []
        azKeyTimes.reserveCapacity(200)
        for _ in 0..<200 {
            let t = measureMs {
                let expected = store.nextExpectedCharacter ?? "a"
                store.handleCharacterInput(expected)
                // Simulate SwiftUI PracticeView body evaluation reading computed properties on each keystroke
                if let w = store.currentWord {
                    _ = store.currentTaskWords.count
                    _ = store.safeGlobalIndex
                    _ = store.totalTasks
                    _ = store.isSavedInNotebook(w)
                    _ = store.nextExpectedCharacter
                }
            }
            azKeyTimes.append(t)
        }
        let azSorted = azKeyTimes.sorted()
        let azP50 = azSorted[azSorted.count / 2]
        let azP95 = azSorted[Int(Double(azSorted.count) * 0.95)]
        let azMax = azSorted.last ?? 0
        print(String(format: "[3] 5,000-word A-Z typing (200 keys + view reads): P50=%.3f ms | P95=%.3f ms | Max=%.3f ms", azP50, azP95, azMax))

        // 4. Keystroke hot-path stress under Shuffle 5,000-word deck (200 keystrokes)
        store.settings.wordOrder = .shuffle
        store.globalIndex = 0
        var shufKeyTimes: [Double] = []
        shufKeyTimes.reserveCapacity(200)
        for _ in 0..<200 {
            let t = measureMs {
                let expected = store.nextExpectedCharacter ?? "a"
                store.handleCharacterInput(expected)
                if let w = store.currentWord {
                    _ = store.currentTaskWords.count
                    _ = store.safeGlobalIndex
                    _ = store.totalTasks
                    _ = store.isSavedInNotebook(w)
                    _ = store.nextExpectedCharacter
                }
            }
            shufKeyTimes.append(t)
        }
        let shufSorted = shufKeyTimes.sorted()
        print(String(format: "[4] 5,000-word Shuffle typing (200 keys + view reads): P50=%.3f ms | P95=%.3f ms | Max=%.3f ms",
                     shufSorted[shufSorted.count / 2],
                     shufSorted[Int(Double(shufSorted.count) * 0.95)],
                     shufSorted.last ?? 0))

        // 5. Library 15-deck progress rendering (10 consecutive renders with 2,000 notebook + 5,000 events)
        var libRenderTimes: [Double] = []
        for _ in 0..<10 {
            let t = measureMs {
                for meta in OfficialCatalog.dictionaries {
                    _ = store.deckProgress(for: meta.id)
                }
            }
            libRenderTimes.append(t)
        }
        let libAvg = libRenderTimes.reduce(0, +) / Double(libRenderTimes.count)
        print(String(format: "[5] LibraryView 15-deck progress (2k nb + 5k events): avg=%.3f ms/render | max=%.3f ms", libAvg, libRenderTimes.max() ?? 0))

        // 6. Dashboard + DueQueue + Streak repeated access (10 renders with 2,000 nb + 5,000 events)
        var dashTimes: [Double] = []
        for _ in 0..<10 {
            let t = measureMs {
                _ = store.dueWords.count
                _ = store.streakSummary.currentStreak
                _ = store.masteryDashboard.independentAccuracy
            }
            dashTimes.append(t)
        }
        let dashAvg = dashTimes.reduce(0, +) / Double(dashTimes.count)
        print(String(format: "[6] Report/Due/Streak view reads (2k nb + 5k events): avg=%.3f ms/render | max=%.3f ms", dashAvg, dashTimes.max() ?? 0))

        // 7. Article vocabulary extractor (5,000-word article)
        let paragraph = "Resilient software architecture requires deterministic performance benchmarks, meticulous memory hygiene, and tactile responsive interfaces. Engineers evaluate latency distributions across complex dictionaries while synthesizing expressive typography and efficient concurrency patterns. "
        let longArticle = String(repeating: paragraph, count: 160) // ~5,000 words
        var extractedCount = 0
        let extractMs = measureMs {
            let res = DictionaryEngine.shared.extractVocabulary(from: longArticle, maxWords: 120, minLength: 5)
            extractedCount = res.words.count
        }
        print(String(format: "[7] Article extractor (~5,000 words -> %d terms): %.2f ms", extractedCount, extractMs))

        // 8. PersistedState JSON Encode + Decode (2,000 notebook + 5,000 reviewEvents)
        let snapshot = PersistedState(
            settings: store.settings,
            notebook: nb,
            reviewEvents: events,
            checkIns: checkIns,
            badges: OfficialCatalog.defaultBadges,
            history: [],
            totalPracticed: 1500,
            learnerProfile: LearnerProfile(),
            dailyPlanDismissedDate: "",
            activeDictId: "general_5000",
            activeSection: .practice,
            practiceMode: .copy,
            globalIndex: 42
        )
        var encodedData = Data()
        let encodeCompactMs = try measureMs {
            encodedData = try JSONEncoder().encode(snapshot)
        }
        let decodeCompactMs = try measureMs {
            _ = try JSONDecoder().decode(PersistedState.self, from: encodedData)
        }
        var prettyData = Data()
        let encodePrettyMs = try measureMs {
            let enc = JSONEncoder()
            enc.outputFormatting = [.prettyPrinted, .sortedKeys]
            prettyData = try enc.encode(snapshot)
        }
        print(String(format: "[8] Persistence JSON (2k nb + 5k ev): compact encode=%.2f ms (%.1f KB) / decode=%.2f ms | pretty+sorted=%.2f ms (%.1f KB)",
                     encodeCompactMs, Double(encodedData.count) / 1024.0, decodeCompactMs,
                     encodePrettyMs, Double(prettyData.count) / 1024.0))

        print("========================================================================\n")
    }
}
