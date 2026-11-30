import AppKit
import RemOutCore

@MainActor
struct Dependencies {
    var sources: InputSourceProvider
    var runningApps: RunningAppsQuery
    var settings: SettingsStore
    var appearanceStore: AppearanceStore
    var languageStore: LanguageStore
    var systemLanguages: [String]
    var iconApplier: IconApplier
    var login: LoginService
    var updater: Updater
    var apps: AppDescriptorResolving
    var inputOption: SystemInputOptionReading
    var observesSystem: Bool
    var seed: (@MainActor (LayoutEngine, UpdatesModel) -> Void)?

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
            languageStore: UserDefaultsLanguageStore(),
            systemLanguages: Locale.preferredLanguages,
            iconApplier: WorkspaceIconApplier(),
            login: SMAppServiceAdapter(),
            updater: SparkleUpdater(),
            apps: WorkspaceAppResolver(),
            inputOption: HIToolboxInputOptionReader(),
            observesSystem: true,
            seed: nil
        )
    }
}

@MainActor
final class AppModel {
    static let shared = AppModel()

    let options: LaunchOptions
    let engine: LayoutEngine
    let login: LoginItemModel
    let updates: UpdatesModel
    let appearance: AppearanceModel
    let language: LanguageModel
    let apps: AppDescriptorResolving
    let keyboardConflict: KeyboardConflictModel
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
        updates = UpdatesModel(updater: deps.updater)
        appearance = AppearanceModel(store: deps.appearanceStore, applier: deps.iconApplier)
        language = LanguageModel(store: deps.languageStore, systemLanguages: deps.systemLanguages)
        apps = deps.apps
        keyboardConflict = KeyboardConflictModel(reader: deps.inputOption)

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
        deps.seed?(engine, updates)
    }
}
