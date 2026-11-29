import AppKit
import Foundation
import RemOutCore
import ServiceManagement

/// Настройки на диске: раскладка по умолчанию и выбор иконок. Больше ничего.
/// Карта «приложение → раскладка» сюда не попадает никогда.
@MainActor
final class UserDefaultsStore: SettingsStore {
    private let key = "defaultSourceID"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    var defaultSourceID: String? {
        get { defaults.string(forKey: key) }
        set { defaults.set(newValue, forKey: key) }
    }
}

@MainActor
final class UserDefaultsAppearanceStore: AppearanceStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    var menuIconID: String? {
        get { defaults.string(forKey: "menuIconID") }
        set { defaults.set(newValue, forKey: "menuIconID") }
    }

    var appIconID: String? {
        get { defaults.string(forKey: "appIconID") }
        set { defaults.set(newValue, forKey: "appIconID") }
    }
}

/// Применяет иконку приложения в системе.
///
/// - Dock: `NSApplication.shared.applicationIconImage` (в памяти, файл не трогаем).
///   Не `NSApp`: он nil, пока приложение не запущено, а AppModel создаётся в `App.init()`.
/// - Finder: `NSWorkspace.setIcon` кладёт `Icon\r` в корень бандла, из-за чего
///   `codesign --verify --strict` перестаёт проходить, пока иконка не снята
///   (`.reset`). Приложение при этом запускается и работает нормально.
///   Поэтому вшитая иконка всегда означает `.reset`: исходный бандл остаётся чистым.
@MainActor
final class WorkspaceIconApplier: IconApplier {
    func setDockIcon(_ id: AppIconID) {
        if let image = IconRenderer.appIconImage(id) {
            NSApplication.shared.applicationIconImage = image
        }
    }

    func setFinderIcon(_ action: FinderIconAction) -> Bool {
        let bundleURL = Bundle.main.bundleURL
        // Запуск не из .app (например, `swift run`): менять в Finder нечего.
        guard bundleURL.pathExtension == "app" else { return true }
        // Нет прав на запись в бандл: Finder не трогаем, Dock и окно уже обновлены.
        guard FileManager.default.isWritableFile(atPath: bundleURL.path) else { return false }

        switch action {
        case .reset:
            return NSWorkspace.shared.setIcon(nil, forFile: bundleURL.path, options: [])
        case .apply(let id):
            guard let image = IconRenderer.appIconImage(id) else { return false }
            return NSWorkspace.shared.setIcon(image, forFile: bundleURL.path, options: [])
        }
    }
}

/// Имя и иконка приложения для таблицы в окне настроек.
struct AppDescriptor {
    let name: String
    let icon: NSImage?
}

@MainActor
protocol AppDescriptorResolving: AnyObject {
    func descriptor(forKey key: String) -> AppDescriptor
}

/// Ключ карты (bundle ID или `pid:<n>`) → имя и иконка через NSWorkspace.
@MainActor
final class WorkspaceAppResolver: AppDescriptorResolving {
    func descriptor(forKey key: String) -> AppDescriptor {
        if key.hasPrefix("pid:"), let pid = Int32(key.dropFirst(4)),
           let app = NSRunningApplication(processIdentifier: pid) {
            return AppDescriptor(name: app.localizedName ?? key, icon: app.icon)
        }
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: key) {
            var name = FileManager.default.displayName(atPath: url.path)
            if name.hasSuffix(".app") { name.removeLast(4) }
            return AppDescriptor(name: name, icon: NSWorkspace.shared.icon(forFile: url.path))
        }
        return AppDescriptor(name: key, icon: nil)
    }
}

/// Режим окна на время его показа: пока окно открыто, в Dock виден значок приложения
/// (иначе окно агента без Dock не выходит на передний план), потом возврат в режим меню.
@MainActor
enum DockPolicy {
    static func windowDidOpen() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate()
    }

    static func windowDidClose() {
        NSApplication.shared.setActivationPolicy(.accessory)
    }
}

/// LoginService поверх SMAppService.mainApp.
@MainActor
final class SMAppServiceAdapter: LoginService {
    var status: LoginStatus {
        switch SMAppService.mainApp.status {
        case .enabled: .enabled
        case .notRegistered: .notRegistered
        case .requiresApproval: .requiresApproval
        case .notFound: .notFound
        @unknown default: .notFound
        }
    }

    func register() throws { try SMAppService.mainApp.register() }
    func unregister() throws { try SMAppService.mainApp.unregister() }
    func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }
}
