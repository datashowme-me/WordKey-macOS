import Foundation
import os

#if canImport(FoundationModels)
import FoundationModels
#endif

enum OnDeviceAIStatus: Equatable {
    case available
    case appleIntelligenceNotEnabled
    case modelNotReady
    case deviceNotEligible
    case osVersionTooOld

    var isAvailable: Bool { self == .available }

    var label: String {
        switch self {
        case .available:
            return "Apple 端侧模型就绪（免 API Key · 100% 本地隐私）"
        case .appleIntelligenceNotEnabled:
            return "系统尚未开启 Apple Intelligence（可在系统设置开启，或降级使用离线词典 / BYOK）"
        case .modelNotReady:
            return "端侧语言模型下载准备中（暂自动降级至离线词典 / BYOK）"
        case .deviceNotEligible:
            return "当前设备不支持 Apple 端侧模型（自动降级至离线词典 / BYOK）"
        case .osVersionTooOld:
            return "需要 macOS 26+ 支持 Apple 端侧模型（当前自动降级至离线词典 / BYOK）"
        }
    }
}

/// WWDC26 P1-4: On-device Apple Intelligence contextual lexicographer via FoundationModels,
/// with automatic availability inspection and zero-friction fallback on older macOS / restricted regions.
final class OnDeviceIntelligence {
    static let shared = OnDeviceIntelligence()

    private let signposter = OSSignposter(subsystem: "me.datashowme.fountype.macos", category: "OnDeviceAI")

    func currentStatus() -> OnDeviceAIStatus {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, iOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return .available
            case .unavailable(let reason):
                switch reason {
                case .appleIntelligenceNotEnabled:
                    return .appleIntelligenceNotEnabled
                case .modelNotReady:
                    return .modelNotReady
                case .deviceNotEligible:
                    return .deviceNotEligible
                @unknown default:
                    return .deviceNotEligible
                }
            }
        }
        #endif
        return .osVersionTooOld
    }

    func explainWordInContext(word: String, sentence: String) async throws -> (meaning: String, contextNote: String) {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, iOS 26.0, *) {
            guard case .available = SystemLanguageModel.default.availability else {
                throw NSError(
                    domain: "Fountype",
                    code: 503,
                    userInfo: [NSLocalizedDescriptionKey: currentStatus().label]
                )
            }

            let spID = signposter.makeSignpostID()
            let interval = signposter.beginInterval("FoundationModelsExplain", id: spID)
            defer { signposter.endInterval("FoundationModelsExplain", interval) }

            let session = LanguageModelSession(
                instructions: "You are a concise bilingual English-Chinese lexicographer. Respond ONLY with valid JSON containing keys 'meaning' (Simplified Chinese within 15 chars) and 'contextNote' (Simplified Chinese usage note within 35 chars)."
            )
            let contextLine = sentence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? word : sentence
            let prompt = "Explain the English word \"\(word)\" in Simplified Chinese based on this context: \"\(contextLine)\". Return ONLY JSON: {\"meaning\":\"...\",\"contextNote\":\"...\"}"
            let response = try await session.respond(to: prompt)
            return DictionaryEngine.parseAiJson(response.content, fallback: "已由 Apple 端侧模型生成本地语境释义")
        }
        #endif
        throw NSError(
            domain: "Fountype",
            code: 501,
            userInfo: [NSLocalizedDescriptionKey: OnDeviceAIStatus.osVersionTooOld.label]
        )
    }
}
