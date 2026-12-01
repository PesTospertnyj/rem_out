#if UI_TESTING
// Test doubles compiled only with -DUI_TESTING, so the release binary contains no test hooks.
import AppKit
import RemOutCore

@MainActor
final class FakeInputSources: InputSourceProvider {
    static let us = InputSource(id: "com.apple.keylayout.US", name: "U.S.")
    static let ru = InputSource(id: "com.apple.keylayout.Russian", name: "Russian")

    var currentSource: InputSource? = FakeInputSources.us

    func current() -> InputSource? { currentSource }
    func enabled() -> [InputSource] { [Self.us, Self.ru] }

    func select(id: String) -> Bool {
        guard let match = enabled().first(where: { $0.id == id }) else { return false }
        currentSource = match
        return true
    }
}

@MainActor
final class FakeRunningApps: RunningAppsQuery {
    func hasLiveInstance(bundleID: String, excludingPID: Int32) -> Bool { false }
}

@MainActor
final class FakeLoginService: LoginService {
    private(set) var status: LoginStatus

    init(status: LoginStatus) { self.status = status }

    func register() throws {
        if status != .requiresApproval { status = .enabled }
    }

    func unregister() throws { status = .notRegistered }
    func openSystemSettings() {}
}

@MainActor
final class FakeUpdater: Updater {
    var automaticallyChecks = true
    var checkInterval = UpdateInterval.daily.seconds
    var onUpdateFound: ((String) -> Void)?
    var onSessionEnded: (() -> Void)?

    func checkForUpdates() { onUpdateFound?("9.9.9") }
}

@MainActor
final class FakeSystemInputOption: SystemInputOptionReading {
    var isOn: Bool

    init(isOn: Bool) { self.isOn = isOn }

    func isPerDocumentSwitchingOn() -> Bool? { isOn }
}

@MainActor
final class SilentIconApplier: IconApplier {
    func setDockIcon(_ action: AppIconAction) {}
    func setFinderIcon(_ action: AppIconAction) -> Bool { true }
}

@MainActor
final class FakeAppResolver: AppDescriptorResolving {
    private let names = [
        "com.apple.Safari": "Safari",
        "ru.keepcoder.Telegram": "Telegram",
        "com.apple.dt.Xcode": "Xcode",
        "com.apple.Notes": "Notes",
        "com.tinyspeck.slackmacgap": "Slack",
    ]

    func descriptor(forKey key: String) -> AppDescriptor {
        // Real rows carry an NSImage icon, which affects row sizing.
        AppDescriptor(name: names[key] ?? key, icon: NSImage(systemSymbolName: "app.fill", accessibilityDescription: nil))
    }
}

enum UITestSupport {
    @MainActor
    private static let seedApps: [(bundleID: String, pid: Int32, source: InputSource)] = [
        ("com.apple.Safari", 1001, FakeInputSources.us),
        ("ru.keepcoder.Telegram", 1002, FakeInputSources.ru),
        ("com.apple.dt.Xcode", 1003, FakeInputSources.us),
        ("com.apple.Notes", 1004, FakeInputSources.ru),
    ]

    @MainActor
    static func dependencies(options: LaunchOptions) -> Dependencies {
        // Not `-AppleInterfaceStyle Dark`: AppKit would take "Dark" for a file to open and show no window.
        if let override = options.appearance {
            NSApplication.shared.appearance = NSAppearance(named: override == .dark ? .darkAqua : .aqua)
        }
        let sources = FakeInputSources()
        // A separate defaults domain: choices survive a relaunch without touching the user's settings.
        let defaults = options.defaultsSuite.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        let inputOption = FakeSystemInputOption(isOn: options.perDocumentInput == .on)
        if options.perDocumentInput == .later {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(3))
                inputOption.isOn = true
            }
        }
        return Dependencies(
            sources: sources,
            runningApps: FakeRunningApps(),
            settings: UserDefaultsStore(defaults: defaults),
            appearanceStore: UserDefaultsAppearanceStore(defaults: defaults),
            languageStore: UserDefaultsLanguageStore(defaults: defaults),
            systemLanguages: options.systemLanguage.map { [$0] } ?? Locale.preferredLanguages,
            iconApplier: SilentIconApplier(),
            login: FakeLoginService(status: options.loginStatus),
            updater: FakeUpdater(),
            apps: FakeAppResolver(),
            inputOption: inputOption,
            observesSystem: false,
            seed: { engine, updates in
                seed(engine, sources: sources, late: options.seedLate)
                if let version = options.updateAvailable { updates.updateFound(version: version) }
            }
        )
    }

    /// Seeds through the normal path; the pause outlasts the 50 ms debounce, which makes seeding asynchronous.
    @MainActor
    private static func seed(_ engine: LayoutEngine, sources: FakeInputSources, late: Bool) {
        Task { @MainActor in
            for app in seedApps { await choose(app, engine: engine, sources: sources) }
            if late {
                // Appears while the Apps tab is already on screen.
                try? await Task.sleep(for: .seconds(3))
                let slack = (bundleID: "com.tinyspeck.slackmacgap", pid: Int32(1005), source: FakeInputSources.ru)
                await choose(slack, engine: engine, sources: sources)
            }
        }
    }

    @MainActor
    private static func choose(
        _ app: (bundleID: String, pid: Int32, source: InputSource),
        engine: LayoutEngine,
        sources: FakeInputSources
    ) async {
        engine.appActivated(AppIdentity(bundleID: app.bundleID, pid: app.pid))
        try? await Task.sleep(for: .milliseconds(70))
        sources.currentSource = app.source
        // The first notification may be swallowed as our own switch; the second records the choice.
        engine.selectedSourceChanged()
        engine.selectedSourceChanged()
    }
}
#endif
