import Foundation

struct DailyTrendPoint: Identifiable, Equatable {
    var id: String { dateKey }
    let dateKey: String
    let label: String
    let wordsPracticed: Int
    let accuracy: Int
    let independentPassRate: Int
}

struct MasteryDashboard {
    let totalTrackedWords: Int
    let verifiedMasteredCount: Int
    let ebbinghausMasteredCount: Int
    let delayed7dEligibleCount: Int
    let delayed7dRetentionRate: Int?
    let delayed30dRetentionRate: Int?
    let independentAccuracy: Int?
    let delayed7dQueue: [WordItem]
    let trend14Days: [DailyTrendPoint]
}

enum MasteryEngine {
    static let msPerDay: Double = 24 * 60 * 60 * 1000

    private static let irregularLemmas: [String: String] = [
        "ran": "run", "running": "run", "runs": "run",
        "went": "go", "gone": "go", "going": "go", "goes": "go",
        "did": "do", "done": "do", "doing": "do", "does": "do",
        "had": "have", "having": "have", "has": "have",
        "made": "make", "making": "make", "makes": "make",
        "took": "take", "taken": "take", "taking": "take", "takes": "take",
        "came": "come", "coming": "come", "comes": "come",
        "saw": "see", "seen": "see", "seeing": "see", "sees": "see",
        "got": "get", "gotten": "get", "getting": "get", "gets": "get",
        "gave": "give", "given": "give", "giving": "give", "gives": "give",
        "found": "find", "finding": "find", "finds": "find",
        "thought": "think", "thinking": "think", "thinks": "think",
        "told": "tell", "telling": "tell", "tells": "tell",
        "became": "become", "becoming": "become", "becomes": "become",
        "left": "leave", "leaving": "leave", "leaves": "leave",
        "felt": "feel", "feels": "feel",
        "brought": "bring", "bringing": "bring", "brings": "bring",
        "began": "begin", "begun": "begin", "beginning": "begin", "begins": "begin",
        "kept": "keep", "keeping": "keep", "keeps": "keep",
        "held": "hold", "holding": "hold", "holds": "hold",
        "wrote": "write", "written": "write", "writing": "write", "writes": "write",
        "stood": "stand", "standing": "stand", "stands": "stand",
        "heard": "hear", "hearing": "hear", "hears": "hear",
        "meant": "mean", "means": "mean",
        "met": "meet", "meets": "meet",
        "paid": "pay", "paying": "pay", "pays": "pay",
        "sat": "sit", "sitting": "sit", "sits": "sit",
        "spoke": "speak", "spoken": "speak", "speaking": "speak", "speaks": "speak",
        "led": "lead", "leading": "lead", "leads": "lead",
        "grew": "grow", "grown": "grow", "growing": "grow", "grows": "grow",
        "lost": "lose", "losing": "lose", "loses": "lose",
        "fell": "fall", "fallen": "fall", "falling": "fall", "falls": "fall",
        "sent": "send", "sending": "send", "sends": "send",
        "built": "build", "builds": "build",
        "understood": "understand", "understanding": "understand",
        "drew": "draw", "drawn": "draw",
        "broke": "break", "broken": "break",
        "spent": "spend",
        "driven": "drive", "drove": "drive", "driving": "drive",
        "bought": "buy", "taught": "teach", "caught": "catch",
        "chose": "choose", "chosen": "choose", "choosing": "choose",
        "flew": "fly", "flown": "fly", "flying": "fly", "flies": "fly",
        "wore": "wear", "worn": "wear", "won": "win", "winning": "win",
        "ate": "eat", "eaten": "eat", "drank": "drink", "drunk": "drink",
        "sang": "sing", "sung": "sing", "swam": "swim", "swum": "swim",
        "slept": "sleep", "knew": "know", "known": "know",
        "children": "child", "men": "man", "women": "woman", "people": "person",
        "teeth": "tooth", "feet": "foot", "mice": "mouse", "geese": "goose",
        "knives": "knife", "wives": "wife", "lives": "life", "wolves": "wolf",
        "halves": "half", "shelves": "shelf",
        "better": "good", "best": "good", "worse": "bad", "worst": "bad",
    ]

    private static let invariantWords: Set<String> = [
        "always", "analysis", "axis", "basis", "bias", "bonus", "boss", "bus", "business",
        "campus", "canvas", "chaos", "chess", "chorus", "class", "compass", "consensus",
        "crisis", "cross", "curious", "diagnosis", "discuss", "dress", "emphasis", "famous",
        "focus", "gas", "genius", "glass", "grass", "guess", "hypothesis", "illness",
        "lens", "less", "loss", "mass", "mess", "minus", "miss", "news", "obvious", "plus",
        "previous", "princess", "process", "progress", "radius", "religious", "series",
        "serious", "species", "status", "stress", "success", "surplus", "tennis", "thesis",
        "thus", "various", "virus", "witness", "yes",
        "bed", "bred", "fed", "fled", "hundred", "indeed", "need", "red", "seed", "shed",
        "speed", "wed", "wicked", "naked", "sacred", "hatred", "kindred", "beloved",
        "bring", "ceiling", "cling", "during", "evening", "everything", "fling", "king",
        "lightning", "morning", "nothing", "offspring", "pudding", "ring", "sibling", "sing",
        "sling", "something", "spring", "sting", "string", "swing", "thing", "wedding",
        "wing", "wring", "interesting", "amazing", "exciting", "boring", "surprising",
        "outstanding", "meaning", "feeling", "building", "meeting", "training", "learning",
    ]

    private static let silentEStems: Set<String> = [
        "achiev", "acquir", "activat", "admir", "advanc", "advis", "agre", "allocat", "analyz",
        "announc", "apologiz", "appreciat", "argu", "arrang", "arriv", "assum", "assur", "balanc",
        "behav", "believ", "breath", "calculat", "captur", "car", "caus", "celebrat", "challeng",
        "chang", "charg", "chas", "choos", "cit", "clos", "collaborat", "combin", "communicat",
        "compar", "compet", "complet", "compos", "concentrat", "conclud", "configur", "confus",
        "conserv", "constitut", "consum", "continu", "contribut", "convinc", "cooperat", "coordinat",
        "creat", "criticiz", "danc", "dat", "debat", "decid", "declar", "declin", "decreas",
        "dedicat", "defin", "delet", "demonstrat", "deriv", "describ", "deserv", "desir",
        "determin", "devot", "disagre", "disciplin", "distribut", "divid", "dominat", "driv",
        "educat", "eliminat", "emerg", "emphasiz", "enabl", "encourag", "engag", "enhanc",
        "ensur", "escap", "estimat", "evaluat", "evolv", "examin", "exchang", "exclud", "execut",
        "exercis", "experienc", "explor", "expos", "facilitat", "featur", "figur", "financ",
        "forc", "forgiv", "formulat", "fram", "freez", "generat", "graduat", "guarante", "guid",
        "handl", "hesitat", "ignor", "illustrat", "imagin", "improv", "includ", "incorporat",
        "increas", "indicat", "influenc", "initiat", "innovat", "inspir", "integrat", "introduc",
        "investigat", "invit", "involv", "isolat", "issu", "judg", "leav", "leverag", "licens",
        "lik", "liv", "locat", "los", "lov", "manag", "manipulat", "measur", "memoriz", "merg",
        "migrat", "minimiz", "motivat", "mov", "nam", "navigat", "negotiat", "notic", "observ",
        "operat", "oppos", "optimiz", "organiz", "overcom", "participat", "paus", "perceiv",
        "persuad", "plac", "practic", "prepar", "preserv", "prioritiz", "produc", "promot",
        "pronounc", "propos", "prov", "provid", "pursu", "rais", "realiz", "receiv", "recogniz",
        "reduc", "refin", "refus", "regulat", "relat", "releas", "reliev", "remov", "replac",
        "replicat", "requir", "rescu", "reserv", "resid", "resolv", "resourc", "restor", "resum",
        "retir", "retriev", "revis", "rotat", "rul", "sacrific", "sav", "scal", "schedul",
        "secur", "separat", "serv", "settl", "shak", "shap", "shar", "simulat", "smil", "solv",
        "sourc", "specializ", "stabiliz", "stat", "stimulat", "stor", "striv", "structur",
        "struggl", "substitut", "summariz", "suppos", "surfac", "surviv", "synchroniz", "tak",
        "terminat", "tolerat", "trac", "trad", "translat", "typ", "undermin", "updat", "upgrad",
        "us", "utiliz", "validat", "valu", "violat", "vot", "wak", "wast", "welcom", "writ"
    ]

    private static let derivationalSuffixes = [
        "ment", "tion", "sion", "ness", "ity", "ship", "hood", "able", "ible",
        "ful", "less", "ous", "ive", "ical", "al", "er", "or", "ist", "ism"
    ]

    static func normalizeLemma(_ rawWord: String) -> String {
        let clean = rawWord.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !clean.isEmpty else { return "" }
        if clean.contains(" ") || clean.count <= 2 { return clean }
        if invariantWords.contains(clean) { return clean }
        if let irregular = irregularLemmas[clean] { return irregular }

        for suffix in derivationalSuffixes {
            if clean.hasSuffix(suffix) { return clean }
        }

        if clean.hasSuffix("ies"), clean.count > 4 {
            return String(clean.dropLast(3)) + "y"
        }
        if clean.hasSuffix("ied"), clean.count > 4 {
            return String(clean.dropLast(3)) + "y"
        }
        if clean.hasSuffix("ing"), clean.count > 5 {
            let stem = String(clean.dropLast(3))
            if stem.count >= 3 {
                let last = stem.last!
                let secondLast = stem[stem.index(stem.endIndex, offsetBy: -2)]
                if last == secondLast && !["l", "s", "f", "z"].contains(last) {
                    return String(stem.dropLast())
                }
            }
            if silentEStems.contains(stem) {
                return stem + "e"
            }
            return stem
        }
        if clean.hasSuffix("ed"), clean.count > 4 {
            let stem = String(clean.dropLast(2))
            if stem.count >= 3 {
                let last = stem.last!
                let secondLast = stem[stem.index(stem.endIndex, offsetBy: -2)]
                if last == secondLast && !["l", "s", "f", "z"].contains(last) {
                    return String(stem.dropLast())
                }
            }
            if silentEStems.contains(stem) {
                return stem + "e"
            }
            return stem
        }
        if clean.hasSuffix("es"), clean.count > 4 {
            let stem = String(clean.dropLast(2))
            if stem.hasSuffix("ch") || stem.hasSuffix("sh") || stem.hasSuffix("x") || stem.hasSuffix("z") || stem.hasSuffix("s") {
                return stem
            }
            if silentEStems.contains(stem) {
                return stem + "e"
            }
        }
        if clean.hasSuffix("s"), !clean.hasSuffix("ss"), !clean.hasSuffix("us"), !clean.hasSuffix("is"), clean.count > 3 {
            return String(clean.dropLast())
        }
        return clean
    }

    static func mergeWordContexts(_ existing: [WordContextRecord], incoming: WordContextRecord) -> [WordContextRecord] {
        let trimmedSentence = incoming.sentence.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSentence.isEmpty || (incoming.sourceUrl?.isEmpty == false) else {
            return existing
        }
        var next = existing
        let normalizedSentence = trimmedSentence.lowercased()
        if let idx = next.firstIndex(where: {
            $0.sentence.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == normalizedSentence &&
            ($0.sourceUrl ?? "") == (incoming.sourceUrl ?? "")
        }) {
            next[idx] = incoming
            return Array(next.prefix(8))
        }
        next.insert(incoming, at: 0)
        return Array(next.prefix(8))
    }

    static func buildContextCloze(word: WordItem) -> String? {
        let sentence = word.sentence.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sentence.isEmpty else { return nil }
        let target = word.word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !target.isEmpty else { return sentence }
        let escaped = NSRegularExpression.escapedPattern(for: target)
        let pattern = "\\b\(escaped)(?:s|es|ed|ing)?\\b"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return sentence
        }
        let range = NSRange(sentence.startIndex..<sentence.endIndex, in: sentence)
        let blank = String(repeating: "_", count: max(4, min(target.count, 12)))
        let replaced = regex.stringByReplacingMatches(in: sentence, options: [], range: range, withTemplate: " [\(blank)] ")
        if replaced == sentence {
            return "\(sentence)  [\(blank)]"
        }
        return replaced
    }

    static func computeDashboard(
        notebook: [NotebookWordItem],
        reviewEvents: [ReviewEvent],
        checkIns: [String: DailyCheckInRecord],
        nowMs: Double = Date().timeIntervalSince1970 * 1000
    ) -> MasteryDashboard {
        let verifiedCount = notebook.filter { $0.verifiedMastered }.count
        let masteredCount = notebook.filter { $0.isMastered }.count

        let independentEvents = reviewEvents.filter { $0.mode.isIndependent }
        let independentAccuracy: Int? = independentEvents.isEmpty ? nil : Int(round(
            Double(independentEvents.filter { $0.firstAttemptCorrect }.count) / Double(independentEvents.count) * 100.0
        ))

        let sevenDaysMs = 7.0 * msPerDay
        let thirtyDaysMs = 30.0 * msPerDay

        let delayed7dEvents = independentEvents.filter { ev in
            guard let prev = ev.previousExposureAt else { return false }
            return (ev.reviewedAt - prev) >= sevenDaysMs
        }
        let delayed7dRate: Int? = delayed7dEvents.isEmpty ? nil : Int(round(
            Double(delayed7dEvents.filter { $0.firstAttemptCorrect }.count) / Double(delayed7dEvents.count) * 100.0
        ))

        let delayed30dEvents = independentEvents.filter { ev in
            guard let prev = ev.previousExposureAt else { return false }
            return (ev.reviewedAt - prev) >= thirtyDaysMs
        }
        let delayed30dRate: Int? = delayed30dEvents.isEmpty ? nil : Int(round(
            Double(delayed30dEvents.filter { $0.firstAttemptCorrect }.count) / Double(delayed30dEvents.count) * 100.0
        ))

        let delayed7dQueue = notebook.filter { item in
            let anchor = item.firstIndependentPassAt ?? item.addedAt
            let elapsed = nowMs - anchor
            guard elapsed >= sevenDaysMs else { return false }
            let lastInd = item.lastIndependentPassAt ?? 0
            return (nowMs - lastInd) >= sevenDaysMs
        }.map { $0.toWordItem() }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date(timeIntervalSince1970: nowMs / 1000))
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd"

        var trend: [DailyTrendPoint] = []
        for offset in stride(from: -13, through: 0, by: 1) {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            let key = RetentionEngine.localDateKey(for: day)
            let rec = checkIns[key]
            let dayStartMs = day.timeIntervalSince1970 * 1000
            let dayEndMs = dayStartMs + msPerDay
            let dayInd = independentEvents.filter { $0.reviewedAt >= dayStartMs && $0.reviewedAt < dayEndMs }
            let indRate = dayInd.isEmpty ? (rec?.accuracy ?? 0) : Int(round(
                Double(dayInd.filter { $0.firstAttemptCorrect }.count) / Double(dayInd.count) * 100.0
            ))
            trend.append(DailyTrendPoint(
                dateKey: key,
                label: formatter.string(from: day),
                wordsPracticed: rec?.wordsPracticed ?? 0,
                accuracy: rec?.accuracy ?? 0,
                independentPassRate: indRate
            ))
        }

        return MasteryDashboard(
            totalTrackedWords: notebook.count,
            verifiedMasteredCount: verifiedCount,
            ebbinghausMasteredCount: masteredCount,
            delayed7dEligibleCount: delayed7dQueue.count,
            delayed7dRetentionRate: delayed7dRate,
            delayed30dRetentionRate: delayed30dRate,
            independentAccuracy: independentAccuracy,
            delayed7dQueue: delayed7dQueue,
            trend14Days: trend
        )
    }

    static func buildAnkiTSV(notebook: [NotebookWordItem]) -> String {
        var lines = ["#separator:tab", "#html:false", "#tags column:5"]
        for item in notebook {
            let clean: (String) -> String = {
                $0.replacingOccurrences(of: "\t", with: " ")
                  .replacingOccurrences(of: "\n", with: " ")
                  .trimmingCharacters(in: .whitespacesAndNewlines)
            }
            let phonetic = item.phoneticAmE.isEmpty ? item.phoneticBrE : item.phoneticAmE
            let meaning = [item.pos, item.meaning].filter { !$0.isEmpty }.joined(separator: " ")
            let example = item.sentence
            let tags = (["fountype"] + item.tags).map { $0.replacingOccurrences(of: " ", with: "_") }.joined(separator: " ")
            lines.append([clean(item.word), clean(phonetic), clean(meaning), clean(example), clean(tags)].joined(separator: "\t"))
        }
        return lines.joined(separator: "\n")
    }

    static func buildCSV(notebook: [NotebookWordItem]) -> String {
        let esc: (String) -> String = { raw in
            let s = raw.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(s)\""
        }
        var lines = ["Word,Lemma,Phonetic_US,Phonetic_UK,POS,Meaning,Example,Stage,Mistakes,Mastered,Verified,Tags"]
        for item in notebook {
            lines.append([
                esc(item.word),
                esc(item.lemma),
                esc(item.phoneticAmE),
                esc(item.phoneticBrE),
                esc(item.pos),
                esc(item.meaning),
                esc(item.sentence),
                "\(item.reviewStage)/\(RetentionEngine.maxStage)",
                "\(item.mistakeCount)",
                item.isMastered ? "Yes" : "No",
                item.verifiedMastered ? "Yes" : "No",
                esc(item.tags.joined(separator: "; "))
            ].joined(separator: ","))
        }
        return "\u{FEFF}" + lines.joined(separator: "\n")
    }
}
