import Foundation
import MetricKit
import os

/// WWDC26 P1-3: Subscribes to MetricKit performance & diagnostic payloads (hangs, crashes, CPU/memory)
/// and stores compact local snapshots for release health observability.
final class DiagnosticsMonitor: NSObject, MXMetricManagerSubscriber {
    static let shared = DiagnosticsMonitor()

    private let logger = Logger(subsystem: "me.datashowme.fountype.macos", category: "MetricKit")
    private let diagnosticsDir: URL
    private var isStarted = false

    override init() {
        self.diagnosticsDir = PersistenceStore.shared.appSupportDirectory
            .appendingPathComponent("diagnostics", isDirectory: true)
        super.init()
    }

    func start() {
        guard !isStarted else { return }
        isStarted = true
        try? FileManager.default.createDirectory(at: diagnosticsDir, withIntermediateDirectories: true)
        MXMetricManager.shared.add(self)
        logger.info("MetricKit subscriber registered")
    }

    func stop() {
        guard isStarted else { return }
        isStarted = false
        MXMetricManager.shared.remove(self)
    }

    func didReceive(_ payloads: [MXMetricPayload]) {
        logger.info("Received \(payloads.count) MetricKit metric payload(s)")
        for payload in payloads {
            persistSnapshot(data: payload.jsonRepresentation(), prefix: "metrics")
        }
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        logger.notice("Received \(payloads.count) MetricKit diagnostic payload(s)")
        for payload in payloads {
            persistSnapshot(data: payload.jsonRepresentation(), prefix: "diagnostics")
        }
    }

    private func persistSnapshot(data: Data, prefix: String) {
        let ts = Int(Date().timeIntervalSince1970)
        let target = diagnosticsDir.appendingPathComponent("\(prefix)-\(ts).json")
        try? data.write(to: target, options: .atomic)
        pruneOldSnapshots(keepMax: 10)
    }

    private func pruneOldSnapshots(keepMax: Int) {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: diagnosticsDir,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: .skipsHiddenFiles
        ), files.count > keepMax else { return }

        let sorted = files.sorted { a, b in
            let da = (try? a.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            let db = (try? b.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return da > db
        }
        for stale in sorted.dropFirst(keepMax) {
            try? FileManager.default.removeItem(at: stale)
        }
    }
}
