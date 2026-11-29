import AppKit
import RemOutCore

/// Всё, что подставляется в боевом и тестовом режимах по-разному.
@MainActor
struct Dependencies {
    var sources: InputSourceProvider
    var runningApps: RunningAppsQuery
    var settings: SettingsStore
    var appearanceStore: AppearanceStore
    var iconApplier: IconApplier
    var login: LoginService
    var apps: AppDescriptorResolving
    /// Слушать ли настоящие системные уведомления (в UI-тестах нет).
    var observesSystem: Bool
    /// Начальное наполнение движка (только UI-тесты).
    var seed: (@MainActor (LayoutEngine) -> Void)?

    static func make(options: LaunchOptions) -> Dependencies {
        #if UI_TESTING
        if options.uiTesting { return UITestSupport.dependencies(options: options) }
        #endif
        return production()
    }

    private static func production() -> Dependencies {
        Dependencies(
            sources: TISInputSources(),
            runningApps: WorkspaceRunningApps(),
            settings: UserDefaultsStore(),
            appearanceStore: UserDefaultsAppearanceStore(),
            iconApplier: WorkspaceIconApplier(),
            login: SMAppServiceAdapter(),
            apps: WorkspaceAppResolver(),
            observesSystem: true,
            seed: nil
        )
    }
}

/// Корень композиции: собирает граф зависимостей и запускает наблюдение за системой.
@MainActor
final class AppModel {
    static let shared = AppModel()

    let options: LaunchOptions
    let engine: LayoutEngine
    let login: LoginItemModel
    let appearance: AppearanceModel
    let apps: AppDescriptorResolving
    private var bridge: SystemEventBridge?

    private init() {
        let options = LaunchOptions(arguments: CommandLine.arguments)
        let deps = Dependencies.make(options: options)

        self.options = options
        engine = LayoutEngine(
            sources: deps.sources,
            runningApps: deps.runningApps,
            store: deps.settings,
            ownBundleID: Bundle.main.bundleIdentifier
        )
        login = LoginItemModel(service: deps.login)
        appearance = AppearanceModel(store: deps.appearanceStore, applier: deps.iconApplier)
        apps = deps.apps

        let front = deps.observesSystem
            ? NSWorkspace.shared.frontmostApplication.map {
                AppIdentity(bundleID: $0.bundleIdentifier, pid: $0.processIdentifier)
            }
            : nil
        engine.start(frontmost: front)
        appearance.reconcile()

        if deps.observesSystem {
            let bridge = SystemEventBridge(engine: engine)
            bridge.start()
            self.bridge = bridge
        }
        deps.seed?(engine)
    }
}
