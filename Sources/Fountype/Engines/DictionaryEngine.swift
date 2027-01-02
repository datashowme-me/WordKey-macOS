import Foundation
import os

private struct RawDictEntry: Decodable {
    let name: String?
    let word: String?
    let syllables: String?
    let usphone: String?
    let ukphone: String?
    let phon_n_am: String?
    let phon_br: String?
    let trans: TransValue?
    let definition: String?
    let meaning: String?
    let example: String?
    let exampleCn: String?
    let passageId: String?
    let passageTitle: String?
    let passage: String?
    let passageCn: String?
    let sourceTitle: String?

    enum TransValue: Decodable {
        case array([String])
        case string(String)

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let arr = try? container.decode([String].self) {
                self = .array(arr)
            } else if let str = try? container.decode(String.self) {
                self = .string(str)
            } else {
                self = .string("")
            }
        }
    }
}

private struct PassageEntry: Decodable {
    let title: String
    let text: String
    let cn: String
}

final class DictionaryEngine {
    static let shared = DictionaryEngine()

    private let signposter = OSSignposter(subsystem: "me.datashowme.fountype.macos", category: "Dictionary")
    private let lock = NSLock()
    private var dictCache: [String: [WordItem]] = [:]
    private var passagesCache: [String: PassageEntry]?
    private var dynamicIndex: [String: OfficialCatalog.CoreEntry] = [:]
    private var hasWarmedUp = false

    private static let stopWords: Set<String> = [
        "the", "be", "to", "of", "and", "a", "in", "that", "have", "i",
        "it", "for", "not", "on", "with", "he", "as", "you", "do", "at",
        "this", "but", "his", "by", "from", "they", "we", "say", "her", "she",
        "or", "an", "will", "my", "one", "all", "would", "there", "their", "what",
        "so", "up", "out", "if", "about", "who", "get", "which", "go", "me",
        "when", "make", "can", "like", "time", "no", "just", "him", "know", "take",
        "people", "into", "year", "your", "good", "some", "could", "them", "see", "other",
        "than", "then", "now", "look", "only", "come", "its", "over", "think", "also",
        "back", "after", "use", "two", "how", "our", "work", "first", "well", "way",
        "even", "new", "want", "because", "any", "these", "give", "day", "most", "us",
        "is", "are", "was", "were", "been", "has", "had", "did", "does", "am",
        "more", "very", "much", "such", "may", "might", "must", "should", "while",
        "where", "every", "both", "each", "those", "through", "without", "within",
        "between", "under", "above", "during", "before", "since", "until", "against",
        "onto", "upon", "around", "among", "across", "behind", "beyond",
        "being", "having", "doing", "made", "using", "used", "often", "still", "rather"
    ]

    static func locateResource(subdirectory: String, filename: String) -> URL? {
        if let bundleURL = Bundle.main.resourceURL?.appendingPathComponent(subdirectory).appendingPathComponent(filename),
           FileManager.default.fileExists(atPath: bundleURL.path) {
            return bundleURL
        }
        // Fallback when running via `swift run` inside the repository root
        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let candidates = [
            cwd.appendingPathComponent("Resources/\(subdirectory)/\(filename)"),
            cwd.appendingPathComponent("../Resources/\(subdirectory)/\(filename)")
        ]
        for url in candidates {
            let standardized = url.standardizedFileURL
            if FileManager.default.fileExists(atPath: standardized.path) {
                return standardized
            }
        }
        return nil
    }

    private func loadPassagesMap() -> [String: PassageEntry] {
        lock.lock()
        if let cached = passagesCache {
            lock.unlock()
            return cached
        }
        lock.unlock()

        guard let url = Self.locateResource(subdirectory: "dicts", filename: "passages.json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: PassageEntry].self, from: data) else {
            return [:]
        }
        lock.lock()
        passagesCache = decoded
        lock.unlock()
        return decoded
    }

    func warmOfflineIndex() {
        lock.lock()
        if hasWarmedUp {
            lock.unlock()
            return
        }
        hasWarmedUp = true
        lock.unlock()

        DispatchQueue.global(qos: .utility).async { [weak self] in
            _ = try? self?.loadOfficialDictionarySync(dictId: "coder")
            _ = try? self?.loadOfficialDictionarySync(dictId: "general_3000")
        }
    }

    func loadOfficialDictionary(dictId: String) async throws -> (meta: DictionaryMeta, words: [WordItem]) {
        try await Task.detached(priority: .userInitiated) {
            try self.loadOfficialDictionarySync(dictId: dictId)
        }.value
    }

    private func loadOfficialDictionarySync(dictId: String) throws -> (meta: DictionaryMeta, words: [WordItem]) {
        let spID = signposter.makeSignpostID()
        let interval = signposter.beginInterval("LoadDictionary", id: spID, "\(dictId, privacy: .public)")
        defer { signposter.endInterval("LoadDictionary", interval) }

        guard let meta = OfficialCatalog.dictionaries.first(where: { $0.id == dictId }) else {
            throw NSError(domain: "Fountype", code: 404, userInfo: [NSLocalizedDescriptionKey: "未找到词库配置: \(dictId)"])
        }

        lock.lock()
        if let cached = dictCache[dictId] {
            lock.unlock()
            return (meta, cached)
        }
        lock.unlock()

        guard let url = Self.locateResource(subdirectory: "dicts", filename: meta.filename) else {
            throw NSError(domain: "Fountype", code: 404, userInfo: [NSLocalizedDescriptionKey: "找不到词库文件: \(meta.filename)"])
        }

        let data = try Data(contentsOf: url)
        let rawList = try JSONDecoder().decode([RawDictEntry].self, from: data)
        let needsPassages = rawList.contains { $0.passageId != nil }
        let passages = needsPassages ? loadPassagesMap() : [:]

        var words: [WordItem] = []
        words.reserveCapacity(rawList.count)
        var newIndexEntries: [String: OfficialCatalog.CoreEntry] = [:]

        for (idx, item) in rawList.enumerated() {
            guard let rawName = Self.normalizeValidAsciiWord(item.name ?? item.word ?? "") else {
                continue
            }

            let usRaw = item.usphone ?? item.phon_n_am ?? ""
            let ukRaw = item.ukphone ?? item.phon_br ?? usRaw
            let phoneticAmE = Self.formatPhonetic(usRaw)
            let phoneticBrE = Self.formatPhonetic(ukRaw)

            let rawTrans: String
            switch item.trans {
            case .array(let arr):
                rawTrans = arr
                    .filter { !$0.hasPrefix("时态:") && !$0.hasPrefix("比较级:") }
                    .joined(separator: "； ")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            case .string(let s):
                rawTrans = s.trimmingCharacters(in: .whitespacesAndNewlines)
            case .none:
                rawTrans = (item.definition ?? item.meaning ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            }

            let (pos, meaning) = Self.extractPosAndMeaning(rawTrans.isEmpty ? "暂无释义" : rawTrans)
            let linkedPassage = item.passageId.flatMap { passages[$0] }
            let difficulty = rawName.count >= 9 ? "hard" : (rawName.count >= 6 ? "medium" : "easy")

            let entry = WordItem(
                id: "\(dictId)-\(idx)",
                word: rawName,
                syllables: item.syllables,
                phoneticAmE: phoneticAmE,
                phoneticBrE: phoneticBrE,
                pos: pos,
                meaning: meaning,
                sentence: item.example ?? "",
                sentenceTranslation: item.exampleCn,
                passageTitle: item.passageTitle ?? linkedPassage?.title,
                passage: item.passage ?? linkedPassage?.text,
                passageTranslation: item.passageCn ?? linkedPassage?.cn,
                sourceTitle: item.sourceTitle,
                difficulty: difficulty,
                frequency: 1
            )
            words.append(entry)

            let key = rawName.lowercased()
            if newIndexEntries[key] == nil {
                newIndexEntries[key] = OfficialCatalog.CoreEntry(
                    phoneticAmE: phoneticAmE,
                    phoneticBrE: phoneticBrE,
                    pos: pos,
                    meaning: meaning
                )
            }
        }

        lock.lock()
        dictCache[dictId] = words
        for (k, v) in newIndexEntries where dynamicIndex[k] == nil {
            dynamicIndex[k] = v
        }
        lock.unlock()

        return (meta, words)
    }

    func lookupWordOffline(
        _ rawWord: String,
        contextSentence: String = "",
        sourceTitle: String = "",
        sourceUrl: String = ""
    ) -> WordItem {
        let clean = rawWord.lowercased().filter { $0.isLetter || $0 == "'" || $0 == "-" }
        let nowId = "lookup-\(clean)-\(Int(Date().timeIntervalSince1970 * 1000))"

        lock.lock()
        let dynHit = dynamicIndex[clean]
        lock.unlock()

        if let hit = OfficialCatalog.coreOfflineLexicon[clean] ?? dynHit {
            return WordItem(
                id: nowId, word: clean, phoneticAmE: hit.phoneticAmE, phoneticBrE: hit.phoneticBrE,
                pos: hit.pos, meaning: hit.meaning, sentence: contextSentence,
                sourceTitle: sourceTitle, sourceUrl: sourceUrl,
                difficulty: clean.count >= 9 ? "hard" : (clean.count >= 6 ? "medium" : "easy")
            )
        }

        let lemma = MasteryEngine.normalizeLemma(clean)
        if lemma != clean && lemma.count >= 3 {
            lock.lock()
            let stemDyn = dynamicIndex[lemma]
            lock.unlock()
            if let hit = OfficialCatalog.coreOfflineLexicon[lemma] ?? stemDyn {
                return WordItem(
                    id: nowId, word: clean, phoneticAmE: hit.phoneticAmE, phoneticBrE: hit.phoneticBrE,
                    pos: hit.pos, meaning: "\(hit.meaning)（原型: \(lemma)）", sentence: contextSentence,
                    sourceTitle: sourceTitle, sourceUrl: sourceUrl,
                    difficulty: clean.count >= 9 ? "hard" : (clean.count >= 6 ? "medium" : "easy")
                )
            }
        }

        return WordItem(
            id: nowId, word: clean, phoneticAmE: "", phoneticBrE: "",
            pos: "", meaning: "离线精简索引未命中（可先载入完整词库或启用 AI 语境释义）",
            sentence: contextSentence, sourceTitle: sourceTitle, sourceUrl: sourceUrl,
            difficulty: clean.count >= 8 ? "hard" : "medium"
        )
    }

    func extractVocabulary(
        from text: String,
        sourceTitle: String = "文章提取词表",
        sourceUrl: String = "",
        maxWords: Int = 100,
        minLength: Int = 4
    ) -> (words: [WordItem], totalTokens: Int) {
        let spID = signposter.makeSignpostID()
        let interval = signposter.beginInterval("ExtractVocabulary", id: spID)
        defer { signposter.endInterval("ExtractVocabulary", interval) }
        let sentences = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: CharacterSet(charactersIn: ".!?\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        struct SeenInfo {
            var sentence: String
            var count: Int
            var order: Int
        }

        var seen: [String: SeenInfo] = [:]
        var totalTokens = 0
        var order = 0

        for sentence in sentences {
            var tokenBytes: [UInt8] = []
            tokenBytes.reserveCapacity(16)
            let flushToken = {
                if tokenBytes.count >= 2 {
                    let token = String(decoding: tokenBytes, as: UTF8.self)
                    totalTokens += 1
                    if token.count >= minLength && !Self.stopWords.contains(token) {
                        if var existing = seen[token] {
                            existing.count += 1
                            seen[token] = existing
                        } else {
                            seen[token] = SeenInfo(sentence: sentence, count: 1, order: order)
                            order += 1
                        }
                    }
                }
                tokenBytes.removeAll(keepingCapacity: true)
            }
            for b in sentence.utf8 {
                if b >= 65 && b <= 90 { // A-Z -> a-z
                    tokenBytes.append(b + 32)
                } else if b >= 97 && b <= 122 { // a-z
                    tokenBytes.append(b)
                } else if !tokenBytes.isEmpty {
                    flushToken()
                }
            }
            if !tokenBytes.isEmpty {
                flushToken()
            }
        }

        lock.lock()
        let dynKeys = Set(dynamicIndex.keys)
        lock.unlock()

        let ranked = seen.sorted { a, b in
            let aKnown = (OfficialCatalog.coreOfflineLexicon[a.key] != nil || dynKeys.contains(a.key)) ? 1 : 0
            let bKnown = (OfficialCatalog.coreOfflineLexicon[b.key] != nil || dynKeys.contains(b.key)) ? 1 : 0
            if aKnown != bKnown { return aKnown > bKnown }
            if a.key.count != b.key.count && (a.key.count >= 7 || b.key.count >= 7) {
                return a.key.count > b.key.count
            }
            return a.value.order < b.value.order
        }.prefix(maxWords)

        let words = ranked.enumerated().map { idx, pair -> WordItem in
            var entry = lookupWordOffline(pair.key, contextSentence: pair.value.sentence, sourceTitle: sourceTitle, sourceUrl: sourceUrl)
            entry.id = "ext-\(idx)-\(pair.key)"
            entry.frequency = pair.value.count
            return entry
        }

        return (words, totalTokens)
    }

    func fetchByokContextDefinition(
        word: String,
        sentence: String,
        config: ByokAiConfig
    ) async throws -> (meaning: String, contextNote: String) {
        let apiKey = config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard config.enabled, !apiKey.isEmpty else {
            throw NSError(domain: "Fountype", code: 400, userInfo: [NSLocalizedDescriptionKey: "请先在偏好设置中启用并填写你的 API Key（仅保存在本地）。"])
        }

        let prompt = "Explain the English word \"\(word)\" in Simplified Chinese based on this context sentence: \"\(sentence.isEmpty ? word : sentence)\". Return ONLY valid JSON: {\"meaning\":\"简洁中文释义(15字内)\",\"contextNote\":\"结合原句的语境用法说明(35字内)\"}"

        let effectiveProvider: AIProviderType = (config.provider != .gemini && config.provider != .custom && apiKey.hasPrefix("AIza"))
            ? .gemini
            : config.provider

        if effectiveProvider == .gemini {
            let baseRoot = (config.baseUrl.contains("googleapis.com") ? config.baseUrl : "https://generativelanguage.googleapis.com/v1beta")
                .trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
            let modelName = (config.provider == .gemini && !config.model.isEmpty ? config.model : "gemini-2.5-flash")
                .replacingOccurrences(of: "^models/", with: "", options: .regularExpression)
            guard let url = URL(string: "\(baseRoot)/models/\(modelName):generateContent?key=\(apiKey)") else {
                throw NSError(domain: "Fountype", code: 400, userInfo: [NSLocalizedDescriptionKey: "Gemini 接口地址无效"])
            }
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 20
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let body: [String: Any] = [
                "contents": [["parts": [["text": prompt]]]],
                "generationConfig": ["responseMimeType": "application/json"]
            ]
            req.httpBody = try JSONSerialization.data(withJSONObject: body)

            let (data, response) = try await URLSession.shared.data(for: req)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                throw NSError(domain: "Fountype", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Gemini 请求失败 (HTTP \(http.statusCode))"])
            }
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            let candidates = json?["candidates"] as? [[String: Any]]
            let content = candidates?.first?["content"] as? [String: Any]
            let parts = content?["parts"] as? [[String: Any]]
            let rawText = parts?.first?["text"] as? String ?? ""
            return Self.parseAiJson(rawText, fallback: "已由自定义 Gemini Key 补全语境释义")
        }

        var endpointStr = config.baseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        if endpointStr.isEmpty {
            endpointStr = effectiveProvider.defaultBaseUrl
        }
        if !endpointStr.lowercased().hasSuffix("/chat/completions") {
            endpointStr += endpointStr.lowercased().hasSuffix("/v1") ? "/chat/completions" : "/v1/chat/completions"
        }
        guard let url = URL(string: endpointStr) else {
            throw NSError(domain: "Fountype", code: 400, userInfo: [NSLocalizedDescriptionKey: "API Base URL 无效"])
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 20
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        let model = config.model.trimmingCharacters(in: .whitespacesAndNewlines)
        let body: [String: Any] = [
            "model": model.isEmpty ? effectiveProvider.defaultModel : model,
            "temperature": 0.2,
            "messages": [
                ["role": "system", "content": "You are a concise bilingual English-Chinese lexicographer. Reply only with JSON."],
                ["role": "user", "content": prompt]
            ]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: req)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw NSError(domain: "Fountype", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "API 请求失败 (HTTP \(http.statusCode))"])
        }
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let choices = json?["choices"] as? [[String: Any]]
        let message = choices?.first?["message"] as? [String: Any]
        let rawText = message?["content"] as? String ?? ""
        return Self.parseAiJson(rawText, fallback: "已由自定义模型补全语境释义")
    }

    static func parseAiJson(_ raw: String, fallback: String) -> (meaning: String, contextNote: String) {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = cleaned.firstIndex(of: "{"), let end = cleaned.lastIndex(of: "}") {
            let sub = String(cleaned[start...end])
            if let data = sub.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                let meaning = (obj["meaning"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let note = (obj["contextNote"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                if !meaning.isEmpty || !note.isEmpty {
                    return (meaning, note.isEmpty ? meaning : note)
                }
            }
        }
        return ("", cleaned.isEmpty ? fallback : String(cleaned.prefix(140)))
    }

    /// Fast single-pass UTF-8 validator & whitespace normalizer for English dictionary headwords.
    /// Equivalent to trimming, collapsing `\\s+` to `" "`, and matching `^[a-zA-Z][a-zA-Z\\s'-]*$`.
    private static func normalizeValidAsciiWord(_ raw: String) -> String? {
        let utf8 = raw.utf8
        guard !utf8.isEmpty else { return nil }
        var out: [UInt8] = []
        out.reserveCapacity(utf8.count)
        var pendingSpace = false

        for b in utf8 {
            let isWhitespace = (b == 32 || b == 9 || b == 10 || b == 13)
            if isWhitespace {
                if !out.isEmpty { pendingSpace = true }
                continue
            }
            let isAlpha = (b >= 65 && b <= 90) || (b >= 97 && b <= 122)
            if out.isEmpty {
                guard isAlpha else { return nil }
                out.append(b)
            } else {
                guard isAlpha || b == 39 || b == 45 else { return nil } // ' or -
                if pendingSpace {
                    out.append(32)
                    pendingSpace = false
                }
                out.append(b)
            }
        }
        guard !out.isEmpty else { return nil }
        return String(decoding: out, as: UTF8.self)
    }

    private static func formatPhonetic(_ raw: String) -> String {
        let cleaned = raw.trimmingCharacters(in: CharacterSet(charactersIn: "[]/ \t\n"))
        return cleaned.isEmpty ? "" : "[\(cleaned)]"
    }

    /// Zero-regex fast-path equivalent to `^([a-z]{1,4}\\.(?:/[a-z]{1,4}\\.)*)\\s*` (case-insensitive).
    private static func extractPosAndMeaning(_ raw: String) -> (pos: String, meaning: String) {
        let utf8 = raw.utf8
        var idx = utf8.startIndex
        var lastValidEnd: String.UTF8View.Index? = nil

        func isAsciiLetter(_ b: UInt8) -> Bool {
            (b >= 65 && b <= 90) || (b >= 97 && b <= 122)
        }

        // First segment: [a-zA-Z]{1,4}\.
        var letters = 0
        while idx < utf8.endIndex && letters < 4 && isAsciiLetter(utf8[idx]) {
            idx = utf8.index(after: idx)
            letters += 1
        }
        guard letters >= 1, idx < utf8.endIndex, utf8[idx] == 46 else { // '.'
            return ("", raw)
        }
        idx = utf8.index(after: idx)
        lastValidEnd = idx

        // Optional repeated segments: /[a-zA-Z]{1,4}\.
        while idx < utf8.endIndex && utf8[idx] == 47 { // '/'
            let slashNext = utf8.index(after: idx)
            var scan = slashNext
            var segLetters = 0
            while scan < utf8.endIndex && segLetters < 4 && isAsciiLetter(utf8[scan]) {
                scan = utf8.index(after: scan)
                segLetters += 1
            }
            if segLetters >= 1, scan < utf8.endIndex, utf8[scan] == 46 {
                idx = utf8.index(after: scan)
                lastValidEnd = idx
            } else {
                break
            }
        }

        guard let posEnd = lastValidEnd else { return ("", raw) }
        let pos = String(raw[..<posEnd]).lowercased()
        var restStart = posEnd
        while restStart < utf8.endIndex {
            let b = utf8[restStart]
            if b == 32 || b == 9 || b == 10 || b == 13 {
                restStart = utf8.index(after: restStart)
            } else {
                break
            }
        }
        let rest = String(raw[restStart...]).trimmingCharacters(in: .whitespacesAndNewlines)
        return (pos, rest.isEmpty ? raw : rest)
    }
}
