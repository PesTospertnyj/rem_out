import Testing
@testable import RemOutCore

@MainActor
@Suite("UpdatesModel")
struct UpdatesModelTests {

    @Test func intervalReflectsTheUpdater() {
        let updater = FakeUpdater()
        updater.checkInterval = UpdateInterval.weekly.seconds

        #expect(UpdatesModel(updater: updater).interval == .weekly)
    }

    @Test func disabledAutomaticChecksMeanNever() {
        let updater = FakeUpdater()
        updater.automaticallyChecks = false

        #expect(UpdatesModel(updater: updater).interval == .never)
    }

    @Test func selectingAnIntervalEnablesChecksAndSetsTheSchedule() {
        let updater = FakeUpdater()
        updater.automaticallyChecks = false
        let model = UpdatesModel(updater: updater)

        model.select(.monthly)

        #expect(updater.automaticallyChecks)
        #expect(updater.checkInterval == UpdateInterval.monthly.seconds)
        #expect(model.interval == .monthly)
    }

    @Test func selectingNeverTurnsChecksOffButKeepsTheSchedule() {
        let updater = FakeUpdater()
        updater.checkInterval = UpdateInterval.weekly.seconds
        let model = UpdatesModel(updater: updater)

        model.select(.never)

        #expect(!updater.automaticallyChecks)
        #expect(updater.checkInterval == UpdateInterval.weekly.seconds)
        #expect(model.interval == .never)
    }

    @Test func foreignIntervalSnapsToTheNearestChoice() {
        let updater = FakeUpdater()
        updater.checkInterval = 5 * 24 * 3600

        #expect(UpdatesModel(updater: updater).interval == .weekly)
    }

    @Test func checkNowAsksTheUpdater() {
        let updater = FakeUpdater()
        let model = UpdatesModel(updater: updater)

        model.checkNow()

        #expect(updater.checkCalls == 1)
    }

    @Test func foundUpdateIsRememberedUntilDismissed() {
        let model = UpdatesModel(updater: FakeUpdater())
        #expect(model.availableVersion == nil)

        model.updateFound(version: "1.2.3")
        #expect(model.availableVersion == "1.2.3")

        model.updateDismissed()
        #expect(model.availableVersion == nil)
    }
}
