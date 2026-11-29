import Observation

/// `status` is a stored property so the UI updates after register/unregister.
@MainActor
@Observable
public final class LoginItemModel {
    public private(set) var status: LoginStatus
    public private(set) var lastError: String?

    @ObservationIgnored private let service: LoginService

    public init(service: LoginService) {
        self.service = service
        self.status = service.status
    }

    public var isEnabled: Bool { status == .enabled }
    public var needsApproval: Bool { status == .requiresApproval }

    public func refresh() {
        status = service.status
    }

    public func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
            lastError = nil
        } catch {
            lastError = String(describing: error)
        }
        refresh()
        if status == .requiresApproval { service.openSystemSettings() }
    }
}
