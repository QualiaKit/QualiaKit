import Foundation
import OSLog

public struct OSLogQualiaDiagnosticsSink: QualiaDiagnosticsSink {
    public init() {}
    public func record(_ event: QualiaDiagnosticEvent) {
        let logger = Logger(subsystem: "com.qualiakit.runtime", category: "diagnostics")
        logger.debug("Qualia schema=1 event=\(String(describing: event), privacy: .private)")
    }
}
