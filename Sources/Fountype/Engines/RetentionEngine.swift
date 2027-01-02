import Foundation

struct ReviewScheduleInfo {
    let label: String
    let stageText: String
    let isDue: Bool
    let isOverdue: Bool
    let isMastered: Bool
}

struct StreakSummary {
    let currentStreak: Int
    let longestStreak: Int
    let activeDays: Int
    let todayRecord: DailyCheckInRecord?
}

enum RetentionEngine {
    /// 6-stage Ebbinghaus forgetting-curve intervals in calendar days
    static let intervalDays: [Int] = [0, 1, 2, 4, 7, 15]
    static let maxStage = 6
    private static let msPerDay: Double = 24 * 60 * 60 * 1000

    static func localDateKey(for date: Date = Date()) -> String {
        let cal = Calendar.current
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 2027, c.month ?? 1, c.day ?? 1)
    }

    static func startOfLocalDayMs(for date: Date = Date()) -> Double {
        Calendar.current.startOfDay(for: date).timeIntervalSince1970 * 1000
    }

    static func endOfLocalDayMs(for date: Date = Date()) -> Double {
        startOfLocalDayMs(for: date) + msPerDay - 1
    }

    static func addLocalDaysMs(from date: Date = Date(), days: Int) -> Double {
        let start = Calendar.current.startOfDay(for: date)
        let target = Calendar.current.date(byAdding: .day, value: days, to: start) ?? start
        return target.timeIntervalSince1970 * 1000
    }

    static func isWordDueToday(_ item: NotebookWordItem, now: Date = Date()) -> Bool {
        if item.isMastered || item.reviewStage >= maxStage { return false }
        let dueAt = item.nextReviewAt ?? startOfLocalDayMs(for: Date(timeIntervalSince1970: item.addedAt / 1000))
        return dueAt <= endOfLocalDayMs(for: now)
    }

    static func dueReviewQueue(from notebook: [NotebookWordItem], now: Date = Date()) -> [NotebookWordItem] {
        notebook
            .filter { isWordDueToday($0, now: now) }
            .sorted { a, b in
                let aDue = a.nextReviewAt ?? 0
                let bDue = b.nextReviewAt ?? 0
                if aDue != bDue { return aDue < bDue }
                if a.mistakeCount != b.mistakeCount { return a.mistakeCount > b.mistakeCount }
                if a.reviewStage != b.reviewStage { return a.reviewStage < b.reviewStage }
                return a.addedAt < b.addedAt
            }
    }

    static func scheduleInfo(for item: NotebookWordItem, now: Date = Date()) -> ReviewScheduleInfo {
        if item.isMastered || item.reviewStage >= maxStage {
            return ReviewScheduleInfo(label: "已掌握", stageText: "\(maxStage)/\(maxStage) 阶", isDue: false, isOverdue: false, isMastered: true)
        }
        let todayStart = startOfLocalDayMs(for: now)
        let targetStart = startOfLocalDayMs(for: Date(timeIntervalSince1970: (item.nextReviewAt ?? todayStart) / 1000))
        let dayDiff = Int(round((targetStart - todayStart) / msPerDay))
        let stageText = "\(item.reviewStage)/\(maxStage) 阶"

        if dayDiff < 0 {
            return ReviewScheduleInfo(label: "逾期 \(-dayDiff) 天", stageText: stageText, isDue: true, isOverdue: true, isMastered: false)
        }
        if dayDiff == 0 {
            return ReviewScheduleInfo(label: "今日到期", stageText: stageText, isDue: true, isOverdue: false, isMastered: false)
        }
        return ReviewScheduleInfo(label: "\(dayDiff) 天后复习", stageText: stageText, isDue: false, isOverdue: false, isMastered: false)
    }

    static func computeStreakSummary(checkIns: [String: DailyCheckInRecord], now: Date = Date()) -> StreakSummary {
        let todayKey = localDateKey(for: now)
        let activeKeys = checkIns.values
            .filter { $0.wordsPracticed > 0 || $0.reviewCleared > 0 }
            .map { $0.date }
            .sorted()

        let activeSet = Set(activeKeys)
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: now)

        var currentStreak = 0
        var probeDate = todayStart
        if !activeSet.contains(todayKey), let yesterday = cal.date(byAdding: .day, value: -1, to: todayStart) {
            if activeSet.contains(localDateKey(for: yesterday)) {
                probeDate = yesterday
            }
        }
        while activeSet.contains(localDateKey(for: probeDate)) {
            currentStreak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: probeDate) else { break }
            probeDate = prev
        }

        var longest = 0
        var running = 0
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        var lastDate: Date?
        for k in activeKeys {
            guard let d = df.date(from: k) else { continue }
            if let prev = lastDate, let nextExpected = cal.date(byAdding: .day, value: 1, to: prev), cal.isDate(d, inSameDayAs: nextExpected) {
                running += 1
            } else {
                running = 1
            }
            longest = max(longest, running)
            lastDate = d
        }

        return StreakSummary(
            currentStreak: currentStreak,
            longestStreak: max(longest, currentStreak),
            activeDays: activeKeys.count,
            todayRecord: checkIns[todayKey]
        )
    }

    static func buildBackupFile(payload: WordKeyBackupPayload) -> WordKeyBackupFile {
        var sanitized = payload
        if var s = sanitized.settings {
            s.byokAi.apiKey = ""
            sanitized.settings = s
        }
        let iso = ISO8601DateFormatter().string(from: Date())
        return WordKeyBackupFile(app: "fountype", schemaVersion: 3, exportedAt: iso, payload: sanitized)
    }

    static func mergeBackup(current: WordKeyBackupPayload, incoming: WordKeyBackupPayload) -> WordKeyBackupPayload {
        // Merge notebook by lemma/word keeping higher mastery & union of mistakes/contexts/tags
        var nbByKey: [String: NotebookWordItem] = [:]
        for item in current.notebook {
            nbByKey[item.lemma.lowercased()] = item
        }
        for inc in incoming.notebook {
            let key = inc.lemma.lowercased()
            if var ex = nbByKey[key] {
                ex.mistakeCount = max(ex.mistakeCount, inc.mistakeCount)
                ex.correctStreak = max(ex.correctStreak, inc.correctStreak)
                ex.reviewStage = max(ex.reviewStage, inc.reviewStage)
                ex.isMastered = ex.isMastered || inc.isMastered
                ex.verifiedMastered = ex.verifiedMastered || inc.verifiedMastered
                ex.isFavorite = ex.isFavorite || inc.isFavorite
                ex.tags = Array(Set(ex.tags + inc.tags)).prefix(10).map { $0 }
                ex.surfaceForms = Array(Set(ex.surfaceForms + inc.surfaceForms)).prefix(12).map { $0 }
                for ctx in inc.contexts {
                    ex.contexts = MasteryEngine.mergeWordContexts(ex.contexts, incoming: ctx)
                }
                nbByKey[key] = ex
            } else {
                nbByKey[key] = inc
            }
        }

        // Merge check-ins keeping max metrics per date
        var mergedCheckIns = current.checkIns
        for (k, inc) in incoming.checkIns {
            if var ex = mergedCheckIns[k] {
                ex.wordsPracticed = max(ex.wordsPracticed, inc.wordsPracticed)
                ex.reviewCleared = max(ex.reviewCleared, inc.reviewCleared)
                ex.correctKeystrokes = max(ex.correctKeystrokes, inc.correctKeystrokes)
                ex.totalKeystrokes = max(ex.totalKeystrokes, inc.totalKeystrokes)
                ex.elapsedSeconds = max(ex.elapsedSeconds, inc.elapsedSeconds)
                ex.maxStreak = max(ex.maxStreak, inc.maxStreak)
                for (w, c) in inc.mistakeWords {
                    ex.mistakeWords[w] = max(ex.mistakeWords[w] ?? 0, c)
                }
                mergedCheckIns[k] = ex
            } else {
                mergedCheckIns[k] = inc
            }
        }

        // Merge review events by id
        var eventMap: [String: ReviewEvent] = [:]
        for ev in (current.reviewEvents ?? []) + (incoming.reviewEvents ?? []) {
            eventMap[ev.id] = ev
        }
        let mergedEvents = Array(eventMap.values.sorted { $0.reviewedAt < $1.reviewedAt }.suffix(5000))

        // Merge badges
        let unlockedIds = Set((current.badges + incoming.badges).filter { $0.unlocked }.map { $0.id })
        let mergedBadges = OfficialCatalog.defaultBadges.map { def in
            var copy = def
            copy.unlocked = unlockedIds.contains(def.id)
            return copy
        }

        let mergedProfile = LearnerProfile(
            studentName: current.learnerProfile.studentName.isEmpty ? incoming.learnerProfile.studentName : current.learnerProfile.studentName,
            gradeLabel: current.learnerProfile.gradeLabel.isEmpty ? incoming.learnerProfile.gradeLabel : current.learnerProfile.gradeLabel,
            parentNote: current.learnerProfile.parentNote.isEmpty ? incoming.learnerProfile.parentNote : current.learnerProfile.parentNote,
            reportTheme: current.learnerProfile.reportTheme
        )

        return WordKeyBackupPayload(
            settings: current.settings,
            notebook: Array(nbByKey.values).sorted { $0.addedAt > $1.addedAt },
            reviewEvents: mergedEvents,
            checkIns: mergedCheckIns,
            badges: mergedBadges,
            history: Array((current.history + incoming.history).suffix(60)),
            totalPracticed: max(current.totalPracticed, incoming.totalPracticed),
            learnerProfile: mergedProfile
        )
    }
}
