import Foundation

@MainActor
public protocol InputSourceProvider: AnyObject {
    func current() -> InputSource?
    func enabled() -> [InputSource]
    func select(id: String) -> Bool
}

@MainActor
public protocol RunningAppsQuery: AnyObject {
    func hasLiveInstance(bundleID: String, excludingPID: Int32) -> Bool
}

@MainActor
public protocol SettingsStore: AnyObject {
    var defaultSourceID: String? { get set }
}

/// Stores raw IDs; `AppearanceModel` validates them against the approved catalog.
@MainActor
public protocol AppearanceStore: AnyObject {
    var menuIconID: String? { get set }
    var appIconID: String? { get set }
}

/// Stores a raw language code; `LanguageModel` validates it against `AppLanguage`.
@MainActor
public protocol LanguageStore: AnyObject {
    var languageCode: String? { get set }
}

/// `nil` means the system value could not be read; the key is undocumented.
@MainActor
public protocol SystemInputOptionReading: AnyObject {
    func isPerDocumentSwitchingOn() -> Bool?
}

public enum AppIconAction: Equatable, Sendable {
    case apply(AppIconID)
    /// Falls back to the icon in the bundle, which follows the system theme and keeps the code signature valid.
    case reset
}

@MainActor
public protocol IconApplier: AnyObject {
    func setDockIcon(_ action: AppIconAction)
    /// Returns false when the icon could not be applied, e.g. the bundle is not writable.
    func setFinderIcon(_ action: AppIconAction) -> Bool
}

/// Owns the check schedule itself (the real one persists it), so the core keeps no copy.
@MainActor
public protocol Updater: AnyObject {
    var automaticallyChecks: Bool { get set }
    var checkInterval: TimeInterval { get set }
    /// Fired when an update is waiting for the user, and again when that session ends.
    var onUpdateFound: ((String) -> Void)? { get set }
    var onSessionEnded: (() -> Void)? { get set }
    func checkForUpdates()
}

public enum LoginStatus: Sendable, Equatable {
    case enabled
    case notRegistered
    case requiresApproval
    case notFound
}

@MainActor
public protocol LoginService: AnyObject {
    var status: LoginStatus { get }
    func register() throws
    func unregister() throws
    func openSystemSettings()
}
