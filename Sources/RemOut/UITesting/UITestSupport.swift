#if UI_TESTING
// Подмены для UI-тестов. Компилируются только в тестовой сборке (-DUI_TESTING),
// в боевой бинарник не попадают. Не трогают ни реальные раскладки, ни иконку Finder.
import AppKit
import RemOutCore

@MainActor
final class FakeInputSources: InputSourceProvider {
    static let us = InputSource(id: "com.apple.keylayout.US", name: "U.S.")
    static let ru = InputSource(id: "com.apple.keylayout.Russian", name: "Русская")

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

/// Статус автозапуска задаётся `--login-status=...`.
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

/// Ничего не меняет в системе: ни Dock, ни Finder.
@MainActor
final class SilentIconApplier: IconApplier {
    func setDockIcon(_ id: AppIconID) {}
    func setFinderIcon(_ action: FinderIconAction) -> Bool { true }
}

@MainActor
final class FakeAppResolver: AppDescriptorResolving {
    private let names = [
        "com.apple.Safari": "Safari",
        "ru.keepcoder.Telegram": "Telegram",
        "com.apple.dt.Xcode": "Xcode",
        "com.apple.Notes": "Заметки",
    ]

    func descriptor(forKey key: String) -> AppDescriptor {
        AppDescriptor(name: names[key] ?? key, icon: nil)
    }
}

enum UITestSupport {
    /// Приложения, которые «уже запомнены» к моменту открытия окна: (bundle ID, PID, раскладка).
    @MainActor
    private static let seedApps: [(bundleID: String, pid: Int32, source: InputSource)] = [
        ("com.apple.Safari", 1001, FakeInputSources.us),
        ("ru.keepcoder.Telegram", 1002, FakeInputSources.ru),
        ("com.apple.dt.Xcode", 1003, FakeInputSources.us),
        ("com.apple.Notes", 1004, FakeInputSources.ru),
    ]

    @MainActor
    static func dependencies(options: LaunchOptions) -> Dependencies {
        // Принудительная тема окна для снимков: `-AppleInterfaceStyle` из аргументов не годится
        // (AppKit принимает «Dark» за файл для открытия и не показывает окно).
        if let override = options.appearance {
            NSApplication.shared.appearance = NSAppearance(named: override == .dark ? .darkAqua : .aqua)
        }
        let sources = FakeInputSources()
        // Отдельный домен UserDefaults: выбор переживает перезапуск, но не пересекается
        // с настройками пользователя и с другими тестами.
        let defaults = options.defaultsSuite.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        return Dependencies(
            sources: sources,
            runningApps: FakeRunningApps(),
            settings: UserDefaultsStore(defaults: defaults),
            appearanceStore: UserDefaultsAppearanceStore(defaults: defaults),
            iconApplier: SilentIconApplier(),
            login: FakeLoginService(status: options.loginStatus),
            apps: FakeAppResolver(),
            observesSystem: false,
            seed: { engine in seed(engine, sources: sources) }
        )
    }

    /// Наполняет движок обычным путём: активация приложения и «выбор пользователя».
    /// Окно debounce (50 мс) обходим паузой, поэтому наполнение асинхронное.
    @MainActor
    private static func seed(_ engine: LayoutEngine, sources: FakeInputSources) {
        Task { @MainActor in
            for app in seedApps {
                engine.appActivated(AppIdentity(bundleID: app.bundleID, pid: app.pid))
                try? await Task.sleep(for: .milliseconds(70))
                sources.currentSource = app.source
                // Первое уведомление может совпасть с нашим переключением и погаситься,
                // второе уже запишет выбор.
                engine.selectedSourceChanged()
                engine.selectedSourceChanged()
            }
        }
    }
}
#endif
