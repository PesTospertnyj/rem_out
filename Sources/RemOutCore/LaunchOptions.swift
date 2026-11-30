public enum AppearanceOverride: String, Sendable {
    case light, dark
}

public enum PerDocumentInputOverride: String, Sendable {
    case on, off
    /// Off at launch, on three seconds later.
    case later
}

/// Launch flags parsed from `ProcessInfo.arguments`; no flags means production behavior.
///
/// `--appearance=` exists because `-AppleInterfaceStyle Dark` makes AppKit treat the value
/// as a file to open, which suppresses the default window.
public struct LaunchOptions: Equatable, Sendable {
    public var uiTesting = false
    public var openSettings = false
    public var loginStatus: LoginStatus = .notRegistered
    public var defaultsSuite: String?
    public var appearance: AppearanceOverride?
    public var seedLate = false
    public var perDocumentInput: PerDocumentInputOverride = .off
    public var systemLanguage: String?
    /// Version the fake updater reports as found, so the menu reminder can be tested.
    public var updateAvailable: String?

    public init(arguments: [String]) {
        for argument in arguments {
            switch argument {
            case "--ui-testing":
                uiTesting = true
            case "--open-settings":
                openSettings = true
            case "--seed-late":
                seedLate = true
            default:
                if let value = Self.value(of: "--login-status=", in: argument),
                   let status = Self.loginStatus(named: value) {
                    loginStatus = status
                } else if let value = Self.value(of: "--appearance=", in: argument),
                          let override = AppearanceOverride(rawValue: value) {
                    appearance = override
                } else if let value = Self.value(of: "--per-document-input=", in: argument),
                          let override = PerDocumentInputOverride(rawValue: value) {
                    perDocumentInput = override
                } else if let value = Self.value(of: "--system-language=", in: argument),
                          !value.isEmpty {
                    systemLanguage = value
                } else if let value = Self.value(of: "--update-available=", in: argument),
                          !value.isEmpty {
                    updateAvailable = value
                } else if let value = Self.value(of: "--defaults-suite=", in: argument),
                          !value.isEmpty {
                    defaultsSuite = value
                }
            }
        }
    }

    private static func value(of prefix: String, in argument: String) -> String? {
        argument.hasPrefix(prefix) ? String(argument.dropFirst(prefix.count)) : nil
    }

    private static func loginStatus(named name: String) -> LoginStatus? {
        switch name {
        case "enabled": .enabled
        case "notRegistered": .notRegistered
        case "requiresApproval": .requiresApproval
        case "notFound": .notFound
        default: nil
        }
    }
}
