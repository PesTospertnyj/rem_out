import AppKit
import Foundation
import RemOutCore
import ServiceManagement

/// With the icon choices, the only thing persisted. The app-to-layout map is never written to disk.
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

@MainActor
final class UserDefaultsLanguageStore: LanguageStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    var languageCode: String? {
        get { defaults.string(forKey: "appLanguage") }
        set { defaults.set(newValue, forKey: "appLanguage") }
    }
}

/// Uses `NSApplication.shared`, not `NSApp`: `NSApp` is still nil in `App.init()`, where AppModel is created.
///
/// `NSWorkspace.setIcon` writes `Icon\r` into the bundle root, which makes
/// `codesign --verify --strict` fail until the icon is removed (the app keeps running).
/// That is why the bundled icon always maps to `.reset`.
@MainActor
final class WorkspaceIconApplier: IconApplier {
    func setDockIcon(_ action: AppIconAction) {
        switch action {
        case .reset:
            // nil makes the Dock show the bundle icon again, which follows the system theme.
            NSApplication.shared.applicationIconImage = nil
        case .apply(let id):
            if let image = IconRenderer.appIconImage(id) {
                NSApplication.shared.applicationIconImage = image
            }
        }
    }

    func setFinderIcon(_ action: AppIconAction) -> Bool {
        let bundleURL = Bundle.main.bundleURL
        // Running outside an .app bundle (swift run, tests): nothing to change.
        guard bundleURL.pathExtension == "app" else { return true }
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

struct AppDescriptor {
    let name: String
    let icon: NSImage?
}

@MainActor
protocol AppDescriptorResolving: AnyObject {
    func descriptor(forKey key: String) -> AppDescriptor
}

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

/// An agent app's window does not come to the front without a Dock presence,
/// so the policy is `.regular` while the window is open.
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

@MainActor
final class HIToolboxInputOptionReader: SystemInputOptionReading {
    func isPerDocumentSwitchingOn() -> Bool? {
        let domain = "com.apple.HIToolbox" as CFString
        // Drops the cached copy, so a change made in System Settings is visible.
        CFPreferencesAppSynchronize(domain)
        let properties = CFPreferencesCopyAppValue("AppleGlobalTextInputProperties" as CFString, domain) as? [String: Any]
        return (properties?["TextInputGlobalPropertyPerContextInput"] as? NSNumber)?.boolValue
    }
}
