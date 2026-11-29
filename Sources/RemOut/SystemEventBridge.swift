import AppKit
import Carbon
import RemOutCore

/// Subscriptions live for the whole app lifetime, so there is no unsubscribe.
@MainActor
final class SystemEventBridge: NSObject {
    private let engine: LayoutEngine
    private var tokens: [NSObjectProtocol] = []

    init(engine: LayoutEngine) {
        self.engine = engine
        super.init()
    }

    func start() {
        let workspace = NSWorkspace.shared.notificationCenter

        // Extract Sendable values inside the closure; the Notification itself must not
        // cross the isolation boundary.
        tokens.append(workspace.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [engine] note in
            guard let app = Self.identity(from: note) else { return }
            MainActor.assumeIsolated { engine.appActivated(app) }
        })

        tokens.append(workspace.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main
        ) { [engine] note in
            guard let app = Self.identity(from: note) else { return }
            MainActor.assumeIsolated { engine.appTerminated(app) }
        })

        // The block-based API has no suspensionBehavior; selectors with .deliverImmediately
        // keep notifications from queuing up while the app is inactive.
        let distributed = DistributedNotificationCenter.default()
        distributed.addObserver(
            self,
            selector: #selector(selectedSourceChanged),
            name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil,
            suspensionBehavior: .deliverImmediately
        )
        distributed.addObserver(
            self,
            selector: #selector(enabledSourcesChanged),
            name: Notification.Name(kTISNotifyEnabledKeyboardInputSourcesChanged as String),
            object: nil,
            suspensionBehavior: .deliverImmediately
        )
    }

    @objc private func selectedSourceChanged(_ note: Notification) {
        engine.selectedSourceChanged()
    }

    @objc private func enabledSourcesChanged(_ note: Notification) {
        engine.enabledSourcesChanged()
    }

    nonisolated private static func identity(from note: Notification) -> AppIdentity? {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        else { return nil }
        return AppIdentity(bundleID: app.bundleIdentifier, pid: app.processIdentifier)
    }
}

@MainActor
final class WorkspaceRunningApps: RunningAppsQuery {
    func hasLiveInstance(bundleID: String, excludingPID: Int32) -> Bool {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).contains {
            $0.processIdentifier != excludingPID && !$0.isTerminated
        }
    }
}
