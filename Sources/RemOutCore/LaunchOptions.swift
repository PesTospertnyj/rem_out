/// Принудительная тема окна (только для UI-тестов и снимков).
public enum AppearanceOverride: String, Sendable {
    case light, dark
}

/// Параметры запуска из `ProcessInfo.arguments`. Без аргументов поведение боевое.
///
/// - `--ui-testing`: подменить системные адаптеры фейками (только в тестовой сборке).
/// - `--open-settings`: сразу открыть окно настроек.
/// - `--login-status=<enabled|notRegistered|requiresApproval|notFound>`: статус автозапуска у фейка.
/// - `--appearance=<light|dark>`: принудительная тема. Аргументы вида `-ключ значение` для этого
///   не годятся: AppKit принимает значение за файл для открытия и не показывает окно по умолчанию.
/// - `--defaults-suite=<имя>`: отдельный домен UserDefaults, чтобы тесты не трогали настройки пользователя.
public struct LaunchOptions: Equatable, Sendable {
    public var uiTesting = false
    public var openSettings = false
    public var loginStatus: LoginStatus = .notRegistered
    public var defaultsSuite: String?
    public var appearance: AppearanceOverride?

    public init(arguments: [String]) {
        for argument in arguments {
            switch argument {
            case "--ui-testing":
                uiTesting = true
            case "--open-settings":
                openSettings = true
            default:
                if let value = Self.value(of: "--login-status=", in: argument),
                   let status = Self.loginStatus(named: value) {
                    loginStatus = status
                } else if let value = Self.value(of: "--appearance=", in: argument),
                          let override = AppearanceOverride(rawValue: value) {
                    appearance = override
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
