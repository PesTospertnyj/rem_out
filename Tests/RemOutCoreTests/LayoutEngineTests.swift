import Testing
@testable import RemOutCore

@MainActor
@Suite("LayoutEngine")
struct LayoutEngineTests {

    // MARK: Key

    @Test func keyUsesBundleID() {
        #expect(AppIdentity(bundleID: "com.a", pid: 1).key == "com.a")
    }

    @Test func keyFallsBackToPID() {
        #expect(AppIdentity(bundleID: nil, pid: 42).key == "pid:42")
    }

    // MARK: Activation and restore

    @Test func unknownAppGetsDefault() {
        let h = Harness(current: ru.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)

        h.engine.appActivated(appA)

        #expect(h.sources.selectCalls == [en.id])
        #expect(h.sources.currentID == en.id)
    }

    @Test func noSelectWhenTargetIsCurrent() {
        let h = Harness(current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)

        h.engine.appActivated(appA)

        #expect(h.sources.selectCalls.isEmpty)
        #expect(h.engine.memory.isEmpty)
    }

    @Test func noDefaultMeansNoSwitch() {
        let h = Harness(enabled: [], current: nil, savedDefault: nil)
        h.engine.start(frontmost: nil)

        h.engine.appActivated(appA)

        #expect(h.engine.defaultSourceID == nil)
        #expect(h.sources.selectCalls.isEmpty)
    }

    @Test func ownBundleActivationIgnored() {
        let h = Harness(current: ru.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)

        h.engine.appActivated(AppIdentity(bundleID: "io.github.pestospertnyj.RemOut", pid: 1))

        #expect(h.sources.selectCalls.isEmpty)
    }

    // MARK: Own window

    @Test func changeWhileOwnWindowIsActiveIsNotRecordedForThePreviousApp() {
        let h = Harness(current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)
        h.clock.advance(by: .milliseconds(60))

        h.engine.appActivated(AppIdentity(bundleID: "io.github.pestospertnyj.RemOut", pid: 1))
        h.clock.advance(by: .milliseconds(60))
        h.userSwitches(to: ru.id)

        #expect(h.engine.memory.isEmpty)
    }

    // MARK: Recording the user's choice

    @Test func userChangeAfterWindowIsRemembered() {
        let h = Harness(current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)
        h.clock.advance(by: .milliseconds(60))

        h.userSwitches(to: ru.id)

        #expect(h.engine.memory[appA.key] == ru.id)
        #expect(h.engine.currentSource == ru)
    }

    @Test func returningRestoresRemembered() {
        let h = Harness(current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)
        h.clock.advance(by: .milliseconds(60))
        h.userSwitches(to: ru.id)

        h.engine.appActivated(appB)
        h.deliverNotification()
        h.clock.advance(by: .milliseconds(60))
        h.engine.appActivated(appA)

        #expect(h.sources.selectCalls == [en.id, ru.id])
        #expect(h.engine.memory == [appA.key: ru.id])
    }

    // MARK: Own switches are not user choices

    @Test func ownProgrammaticChangeIsIgnored() {
        let h = Harness(current: ru.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)
        h.clock.advance(by: .milliseconds(60))

        h.deliverNotification()

        #expect(h.engine.memory.isEmpty)
    }

    @Test func mismatchedChangeWhilePendingIsUserChoice() {
        let h = Harness(current: ru.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)
        h.clock.advance(by: .milliseconds(60))

        h.userSwitches(to: ru.id)

        #expect(h.engine.memory[appA.key] == ru.id)
    }

    @Test func expiredPendingDoesNotSwallowUserChange() {
        let h = Harness(current: ru.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)
        h.clock.advance(by: .milliseconds(600))

        h.deliverNotification()

        #expect(h.engine.memory[appA.key] == en.id)
    }

    // MARK: Debounce blocks only recording

    @Test func changeInsideDebounceWindowIsNotRecorded() {
        let h = Harness(current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)
        h.clock.advance(by: .milliseconds(30))

        h.userSwitches(to: ru.id)

        #expect(h.engine.memory.isEmpty)
    }

    @Test func changeAfterDebounceWindowIsRecorded() {
        let h = Harness(current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)
        h.clock.advance(by: .milliseconds(60))

        h.userSwitches(to: ru.id)

        #expect(h.engine.memory[appA.key] == ru.id)
    }

    @Test func restoreHappensImmediatelyNotAfterDebounce() {
        let h = Harness(current: ru.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)

        h.engine.appActivated(appA)

        #expect(h.sources.selectCalls == [en.id])
    }

    @Test func repeatedSameIDIsNoOp() {
        let h = Harness(current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)
        h.clock.advance(by: .milliseconds(60))
        h.userSwitches(to: ru.id)

        h.deliverNotification()

        #expect(h.engine.memory == [appA.key: ru.id])
    }

    // MARK: App termination

    private func harnessWithRememberedA(_ app: AppIdentity = appA) -> Harness {
        let h = Harness(current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(app)
        h.clock.advance(by: .milliseconds(60))
        h.userSwitches(to: ru.id)
        return h
    }

    @Test func terminateRemovesEntry() {
        let h = harnessWithRememberedA()
        #expect(h.engine.memory[appA.key] == ru.id)

        h.engine.appTerminated(appA)

        #expect(h.engine.memory.isEmpty)
    }

    @Test func terminatePidKeyRemovesEntry() {
        let noBundle = AppIdentity(bundleID: nil, pid: 7)
        let h = harnessWithRememberedA(noBundle)
        #expect(h.engine.memory["pid:7"] == ru.id)

        h.engine.appTerminated(noBundle)

        #expect(h.engine.memory.isEmpty)
    }

    @Test func terminateKeepsEntryWhenOtherInstanceAlive() {
        let h = harnessWithRememberedA()
        h.apps.liveBundleIDs = ["com.a"]

        h.engine.appTerminated(appA)

        #expect(h.engine.memory[appA.key] == ru.id)
    }

    @Test func terminateCurrentClearsCurrentKey() {
        let h = harnessWithRememberedA()

        h.engine.appTerminated(appA)
        h.clock.advance(by: .milliseconds(60))
        h.userSwitches(to: en.id)

        #expect(h.engine.memory.isEmpty)
    }

    // MARK: Failed select

    @Test func failedSelectDropsEntryAndClearsPending() {
        let h = harnessWithRememberedA()
        h.engine.appActivated(appB)
        h.deliverNotification()
        h.clock.advance(by: .milliseconds(60))
        h.sources.selectResult = false

        h.engine.appActivated(appA)

        #expect(h.engine.memory[appA.key] == nil)

        // A lingering pending must not swallow the user's choice.
        h.clock.advance(by: .milliseconds(60))
        h.userSwitches(to: ru.id)
        #expect(h.engine.memory[appA.key] == ru.id)
    }

    // MARK: Enabled sources change

    @Test func disabledSourcesPurgedFromMemory() {
        let h = harnessWithRememberedA()
        #expect(h.engine.memory[appA.key] == ru.id)

        h.sources.enabledList = [en]
        h.engine.enabledSourcesChanged()

        #expect(h.engine.availableSources == [en])
        #expect(h.engine.memory.isEmpty)
    }

    @Test func missingDefaultFallsBackToCurrent() {
        let h = Harness(enabled: [en, ru], current: en.id, savedDefault: ru.id)
        h.engine.start(frontmost: nil)
        #expect(h.engine.defaultSourceID == ru.id)

        h.sources.enabledList = [en, de]
        h.engine.enabledSourcesChanged()

        #expect(h.engine.defaultSourceID == en.id)
        #expect(h.store.defaultSourceID == en.id)
    }

    @Test func missingDefaultFallsBackToFirstWhenCurrentUnknown() {
        let h = Harness(enabled: [en, ru], current: en.id, savedDefault: ru.id)
        h.engine.start(frontmost: nil)

        h.sources.enabledList = [de]
        h.sources.currentID = nil
        h.engine.enabledSourcesChanged()

        #expect(h.engine.defaultSourceID == de.id)
    }

    // MARK: Start

    @Test func startAppliesDefaultToFrontmostAppAndDoesNotRecordIt() {
        let h = Harness(current: ru.id, savedDefault: en.id)

        h.engine.start(frontmost: appA)

        #expect(h.sources.selectCalls == [en.id])
        #expect(h.engine.memory.isEmpty)
    }

    @Test func startKeepsFrontmostAppOnDefaultWithoutSwitching() {
        let h = Harness(current: en.id, savedDefault: en.id)

        h.engine.start(frontmost: appA)

        #expect(h.sources.selectCalls.isEmpty)
        #expect(h.engine.memory.isEmpty)
    }

    @Test func userChangeInFrontmostAppAtStartIsRemembered() {
        let h = Harness(current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: appA)
        h.clock.advance(by: .milliseconds(60))

        h.userSwitches(to: ru.id)

        #expect(h.engine.memory == [appA.key: ru.id])
    }

    @Test func startFallsBackWhenNoSavedDefault() {
        let h = Harness(current: ru.id, savedDefault: nil)

        h.engine.start(frontmost: nil)

        #expect(h.engine.defaultSourceID == ru.id)
        #expect(h.store.defaultSourceID == ru.id)
    }

    @Test func startDiscardsUnavailableSavedDefault() {
        let h = Harness(enabled: [en, ru], current: en.id, savedDefault: de.id)

        h.engine.start(frontmost: nil)

        #expect(h.engine.defaultSourceID == en.id)
    }

    // MARK: Read model for the settings window

    @Test func rememberedListsEntriesSortedByKey() {
        let h = Harness(enabled: [en, ru, de], current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        // B is remembered before A so insertion order differs from key order.
        h.engine.appActivated(appB)
        h.deliverNotification()
        h.clock.advance(by: .milliseconds(60))
        h.userSwitches(to: de.id)
        h.engine.appActivated(appA)
        h.deliverNotification()
        h.clock.advance(by: .milliseconds(60))
        h.userSwitches(to: ru.id)

        #expect(h.engine.remembered == [
            RememberedApp(key: appA.key, sourceID: ru.id),
            RememberedApp(key: appB.key, sourceID: de.id),
        ])
    }

    @Test func rememberedIsEmptyInitially() {
        let h = Harness()
        h.engine.start(frontmost: nil)

        #expect(h.engine.remembered.isEmpty)
    }

    @Test func forgetRemovesEntry() {
        let h = harnessWithRememberedA()
        #expect(h.engine.remembered.count == 1)

        h.engine.forget(key: appA.key)

        #expect(h.engine.remembered.isEmpty)
        #expect(h.engine.memory.isEmpty)
    }

    @Test func forgetUnknownKeyIsNoOp() {
        let h = harnessWithRememberedA()

        h.engine.forget(key: "com.unknown")

        #expect(h.engine.remembered == [RememberedApp(key: appA.key, sourceID: ru.id)])
    }

    @Test func forgottenAppGetsDefaultOnNextActivation() {
        let h = harnessWithRememberedA()
        h.engine.appActivated(appB)
        h.deliverNotification()
        h.clock.advance(by: .milliseconds(60))
        h.engine.forget(key: appA.key)

        h.engine.appActivated(appA)

        #expect(h.sources.selectCalls.last == en.id)
    }

    // MARK: Default selection

    @Test func setDefaultPersists() {
        let h = Harness(current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)

        h.engine.setDefault(ru.id)

        #expect(h.engine.defaultSourceID == ru.id)
        #expect(h.store.defaultSourceID == ru.id)
    }
}
