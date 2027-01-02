import Foundation
import CoreSpotlight
import UniformTypeIdentifiers
import os

/// WWDC26 P1-4: Indexes personal notebook words into macOS Spotlight so pressing ⌘Space
/// lets users search any saved vocabulary word and jump straight into Fountype dictation.
final class SpotlightIndexer {
    static let shared = SpotlightIndexer()

    static let domainIdentifier = "me.datashowme.fountype.notebook"
    static let identifierPrefix = "fountype:word:"

    private let signposter = OSSignposter(subsystem: "me.datashowme.fountype.macos", category: "Spotlight")

    static func uniqueIdentifier(for wordId: String) -> String {
        "\(identifierPrefix)\(wordId)"
    }

    static func extractWordId(from uniqueIdentifier: String) -> String? {
        guard uniqueIdentifier.hasPrefix(identifierPrefix) else { return nil }
        return String(uniqueIdentifier.dropFirst(identifierPrefix.count))
    }

    func makeSearchableItem(for item: NotebookWordItem) -> CSSearchableItem {
        let attrs = CSSearchableItemAttributeSet(contentType: .text)
        let sched = RetentionEngine.scheduleInfo(for: item)

        attrs.title = item.word
        attrs.displayName = item.word
        let posMeaning = [item.pos, item.meaning].filter { !$0.isEmpty }.joined(separator: " ")
        attrs.contentDescription = "\(posMeaning) · \(sched.stageText) · \(sched.label)"

        var keywords = [item.word, item.lemma, "Fountype", "思涌", "生词本"]
        keywords.append(contentsOf: item.surfaceForms)
        keywords.append(contentsOf: item.tags)
        if !item.meaning.isEmpty { keywords.append(item.meaning) }
        attrs.keywords = Array(Set(keywords))

        return CSSearchableItem(
            uniqueIdentifier: Self.uniqueIdentifier(for: item.id),
            domainIdentifier: Self.domainIdentifier,
            attributeSet: attrs
        )
    }

    func reindexAll(_ notebook: [NotebookWordItem]) {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        let items = notebook.prefix(2000).map { makeSearchableItem(for: $0) }
        let spID = signposter.makeSignpostID()
        let interval = signposter.beginInterval("ReindexSpotlight", id: spID, "count=\(items.count)")

        CSSearchableIndex.default().deleteSearchableItems(withDomainIdentifiers: [Self.domainIdentifier]) { _ in
            guard !items.isEmpty else {
                self.signposter.endInterval("ReindexSpotlight", interval)
                return
            }
            CSSearchableIndex.default().indexSearchableItems(items) { _ in
                self.signposter.endInterval("ReindexSpotlight", interval)
            }
        }
    }

    func indexWord(_ item: NotebookWordItem) {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        let searchable = makeSearchableItem(for: item)
        CSSearchableIndex.default().indexSearchableItems([searchable], completionHandler: nil)
    }

    func removeWord(id: String) {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        CSSearchableIndex.default().deleteSearchableItems(
            withIdentifiers: [Self.uniqueIdentifier(for: id)],
            completionHandler: nil
        )
    }
}
