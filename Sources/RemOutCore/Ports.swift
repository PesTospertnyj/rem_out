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

/// Хранилище выбора иконок (в приложении: UserDefaults). Хранит сырые ID,
/// проверку на допустимость делает `AppearanceModel`.
@MainActor
public protocol AppearanceStore: AnyObject {
    var menuIconID: String? { get set }
    var appIconID: String? { get set }
}

/// Что сделать с иконкой файла RemOut.app в Finder.
public enum FinderIconAction: Equatable, Sendable {
    /// Положить кастомную иконку поверх вшитой.
    case apply(AppIconID)
    /// Снять кастомную иконку: бандл снова чистый, подпись валидна.
    case reset
}

/// Применение иконки приложения в системе.
@MainActor
public protocol IconApplier: AnyObject {
    func setDockIcon(_ id: AppIconID)
    /// `false`, если иконку применить не удалось (например, нет доступа к бандлу).
    func setFinderIcon(_ action: FinderIconAction) -> Bool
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
