import AppKit
import RemOutCore
import Testing
@testable import RemOut

/// Regression: AppModel is created in `App.init()`, when `NSApp` is still nil. Touching `NSApp`
/// there crashed the release binary at launch, which UI tests missed because they run with fakes.
@MainActor
@Suite("WorkspaceIconApplier")
struct WorkspaceIconApplierTests {

    @Test func settingDockIconWorksBeforeTheApplicationIsRunning() {
        let applier = WorkspaceIconApplier()

        applier.setDockIcon(.a2)

        #expect(NSApplication.shared.applicationIconImage != nil)
    }

    @Test func finderIconIsLeftAloneWhenNotRunningFromAppBundle() {
        // Outside an .app bundle (swift test, swift run) nothing is touched and it reports success.
        let applier = WorkspaceIconApplier()

        #expect(applier.setFinderIcon(.reset))
        #expect(applier.setFinderIcon(.apply(.a3)))
    }
}
