/// Доступ к источникам ввода системы (в приложении: Carbon TIS).
@MainActor
public protocol InputSourceProvider: AnyObject {
    func current() -> InputSource?
    func enabled() -> [InputSource]
    func select(id: String) -> Bool
}

/// Запрос к списку запущенных приложений.
@MainActor
public protocol RunningAppsQuery: AnyObject {
    /// Есть ли живой экземпляр с этим bundle ID, кроме процесса `excludingPID`.
    func hasLiveInstance(bundleID: String, excludingPID: Int32) -> Bool
}

/// Хранилище единственной настройки: раскладки по умолчанию.
@MainActor
public protocol SettingsStore: AnyObject {
    var defaultSourceID: String? { get set }
}

public enum LoginStatus: Sendable, Equatable {
    case enabled
    case notRegistered
    case requiresApproval
    case notFound
}

/// Автозапуск при входе (в приложении: SMAppService.mainApp).
@MainActor
public protocol LoginService: AnyObject {
    var status: LoginStatus { get }
    func register() throws
    func unregister() throws
    func openSystemSettings()
}
