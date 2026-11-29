import AppKit
import Carbon
import RemOutCore

/// Превращает системные уведомления в вызовы `LayoutEngine`.
/// Подписки живут всё время работы приложения, поэтому отписка не нужна.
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

        // В @Sendable-замыкании достаём только Sendable-значения (AppIdentity),
        // сам Notification через границу изоляции не передаём.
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

        // У блочного API нет suspensionBehavior: используем селекторы с
        // .deliverImmediately, чтобы уведомления не копились, пока мы неактивны.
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

/// RunningAppsQuery поверх NSRunningApplication.
@MainActor
final class WorkspaceRunningApps: RunningAppsQuery {
    func hasLiveInstance(bundleID: String, excludingPID: Int32) -> Bool {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).contains {
            $0.processIdentifier != excludingPID && !$0.isTerminated
        }
    }
}
