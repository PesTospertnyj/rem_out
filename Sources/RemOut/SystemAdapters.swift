import Foundation
import RemOutCore
import ServiceManagement

/// Единственная настройка на диске: раскладка по умолчанию.
/// Карта «приложение → раскладка» сюда не попадает никогда.
@MainActor
final class UserDefaultsStore: SettingsStore {
    private let key = "defaultSourceID"

    var defaultSourceID: String? {
        get { UserDefaults.standard.string(forKey: key) }
        set { UserDefaults.standard.set(newValue, forKey: key) }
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
