import AppKit
import RemOutCore
import Sparkle

/// Sparkle keeps the schedule in `UserDefaults` itself, which is why this adapter stores nothing.
@MainActor
final class SparkleUpdater: NSObject, Updater, @preconcurrency SPUStandardUserDriverDelegate {
    var onUpdateFound: ((String) -> Void)?
    var onSessionEnded: (() -> Void)?

    // Created after `super.init()` because the controller needs `self` as the user driver delegate.
    private var controller: SPUStandardUpdaterController!

    override init() {
        super.init()
        controller = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: self
        )
    }

    var automaticallyChecks: Bool {
        get { controller.updater.automaticallyChecksForUpdates }
        set { controller.updater.automaticallyChecksForUpdates = newValue }
    }

    var checkInterval: TimeInterval {
        get { controller.updater.updateCheckInterval }
        set { controller.updater.updateCheckInterval = newValue }
    }

    func checkForUpdates() {
        // An agent app has no Dock presence, so without this Sparkle's window opens behind other apps.
        NSApplication.shared.activate()
        controller.checkForUpdates(nil)
    }

    // MARK: SPUStandardUserDriverDelegate

    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(
        _ handleShowingUpdate: Bool,
        forUpdate update: SUAppcastItem,
        state: SPUUserUpdateState
    ) {
        onUpdateFound?(update.displayVersionString)
    }

    func standardUserDriverWillFinishUpdateSession() {
        onSessionEnded?()
    }
}
