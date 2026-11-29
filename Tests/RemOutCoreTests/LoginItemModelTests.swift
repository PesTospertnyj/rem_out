import Testing
@testable import RemOutCore

private struct Boom: Error, CustomStringConvertible {
    var description: String { "boom" }
}

@MainActor
@Suite("LoginItemModel")
struct LoginItemModelTests {

    @Test func enableRegistersAndRefreshes() {
        let service = FakeLoginService()
        let model = LoginItemModel(service: service)

        model.setEnabled(true)

        #expect(service.registerCalls == 1)
        #expect(model.status == .enabled)
        #expect(model.isEnabled)
    }

    @Test func disableUnregisters() {
        let service = FakeLoginService()
        service.status = .enabled
        let model = LoginItemModel(service: service)
        model.refresh()

        model.setEnabled(false)

        #expect(service.unregisterCalls == 1)
        #expect(model.status == .notRegistered)
        #expect(!model.isEnabled)
    }

    @Test func errorIsExposedAndClearedOnSuccess() {
        let service = FakeLoginService()
        service.registerError = Boom()
        let model = LoginItemModel(service: service)

        model.setEnabled(true)

        #expect(model.lastError != nil)
        #expect(model.status == .notRegistered)

        service.registerError = nil
        model.setEnabled(true)

        #expect(model.lastError == nil)
        #expect(model.isEnabled)
    }

    @Test func requiresApprovalOpensSettings() {
        let service = FakeLoginService()
        service.statusAfterRegister = .requiresApproval
        let model = LoginItemModel(service: service)

        model.setEnabled(true)

        #expect(service.openSettingsCalls == 1)
        #expect(model.needsApproval)
        #expect(!model.isEnabled)
    }

    @Test func refreshPicksUpExternalChange() {
        let service = FakeLoginService()
        let model = LoginItemModel(service: service)

        service.status = .enabled               // пользователь включил в Системных настройках
        model.refresh()

        #expect(model.isEnabled)
    }
}
