import Observation

/// Tells whether the system "switch to a document's input source" option is on and conflicts with RemOut.
@MainActor
@Observable
public final class KeyboardConflictModel {
    public private(set) var isWarningVisible = false

    @ObservationIgnored private let reader: SystemInputOptionReading

    public init(reader: SystemInputOptionReading) {
        self.reader = reader
        refresh()
    }

    public func refresh() {
        isWarningVisible = reader.isPerDocumentSwitchingOn() ?? false
    }
}
