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

        applier.setDockIcon(.apply(.a2))

        #expect(NSApplication.shared.applicationIconImage != nil)
    }

    @Test func resettingDockIconDropsTheCustomImage() {
        let applier = WorkspaceIconApplier()
        applier.setDockIcon(.apply(.a2))
        let custom = NSApplication.shared.applicationIconImage

        applier.setDockIcon(.reset)

        #expect(NSApplication.shared.applicationIconImage !== custom)
    }

    @Test func finderIconIsLeftAloneWhenNotRunningFromAppBundle() {
        let applier = WorkspaceIconApplier()

        #expect(applier.setFinderIcon(.reset))
        #expect(applier.setFinderIcon(.apply(.a3)))
    }
}
