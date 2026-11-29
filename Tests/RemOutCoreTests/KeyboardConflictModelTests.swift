import Testing
@testable import RemOutCore

@MainActor
@Suite("KeyboardConflictModel")
struct KeyboardConflictModelTests {

    @Test func warningVisibleWhenOptionOn() {
        let model = KeyboardConflictModel(reader: FakeInputOption(isOn: true))

        #expect(model.isWarningVisible)
    }

    @Test func warningHiddenWhenOptionOff() {
        let model = KeyboardConflictModel(reader: FakeInputOption(isOn: false))

        #expect(!model.isWarningVisible)
    }

    @Test func warningHiddenWhenOptionUnreadable() {
        let model = KeyboardConflictModel(reader: FakeInputOption(isOn: nil))

        #expect(!model.isWarningVisible)
    }

    @Test func refreshPicksUpChangedOption() {
        let reader = FakeInputOption(isOn: false)
        let model = KeyboardConflictModel(reader: reader)

        reader.isOn = true
        #expect(!model.isWarningVisible, "no change before refresh")
        model.refresh()
        #expect(model.isWarningVisible)

        reader.isOn = false
        model.refresh()
        #expect(!model.isWarningVisible)
    }
}
