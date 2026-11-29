import Testing
@testable import RemOutCore

@MainActor
@Suite("LayoutEngine")
struct LayoutEngineTests {

    // MARK: R1 — ключ

    @Test func keyUsesBundleID() {
        #expect(AppIdentity(bundleID: "com.a", pid: 1).key == "com.a")
    }

    @Test func keyFallsBackToPID() {
        #expect(AppIdentity(bundleID: nil, pid: 42).key == "pid:42")
    }

    // MARK: R2/R3 — активация и восстановление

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
        // Нет ни источников, ни дефолта: переключать нечего.
        let h = Harness(enabled: [], current: nil, savedDefault: nil)
        h.engine.start(frontmost: nil)

        h.engine.appActivated(appA)

        #expect(h.engine.defaultSourceID == nil)
        #expect(h.sources.selectCalls.isEmpty)
    }

    @Test func ownBundleActivationIgnored() {
        let h = Harness(current: ru.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)

        h.engine.appActivated(AppIdentity(bundleID: "com.local.RemOut", pid: 1))

        #expect(h.sources.selectCalls.isEmpty)
    }

    // MARK: R4 — запись выбора пользователя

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
        h.userSwitches(to: ru.id)               // в A выбрали RU

        h.engine.appActivated(appB)             // в B → дефолт EN
        h.deliverNotification()                 // уведомление о нашем переключении
        h.clock.advance(by: .milliseconds(60))
        h.engine.appActivated(appA)             // возврат в A → RU

        #expect(h.sources.selectCalls == [en.id, ru.id])
        #expect(h.engine.memory == [appA.key: ru.id])
    }

    // MARK: R4 [C1] — собственное переключение не считается выбором пользователя

    @Test func ownProgrammaticChangeIsIgnored() {
        let h = Harness(current: ru.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)             // select(en), ждём уведомление
        h.clock.advance(by: .milliseconds(60))  // окно debounce уже закрыто

        h.deliverNotification()

        #expect(h.engine.memory.isEmpty)
    }

    @Test func mismatchedChangeWhilePendingIsUserChoice() {
        let h = Harness(current: ru.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)             // pending = en
        h.clock.advance(by: .milliseconds(60))

        h.userSwitches(to: ru.id)               // пользователь успел раньше уведомления

        #expect(h.engine.memory[appA.key] == ru.id)
    }

    @Test func expiredPendingDoesNotSwallowUserChange() {
        let h = Harness(current: ru.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        h.engine.appActivated(appA)             // pending = en, уведомление не пришло
        h.clock.advance(by: .milliseconds(600)) // таймаут 500 мс истёк

        h.deliverNotification()                 // это уже выбор пользователя

        #expect(h.engine.memory[appA.key] == en.id)
    }

    // MARK: R4 [C2] — debounce 50 мс блокирует только запись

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
        // Восстановление не ждёт 50 мс: select вызывается синхронно при активации.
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

        h.deliverNotification()                 // дубль уведомления

        #expect(h.engine.memory == [appA.key: ru.id])
    }

    // MARK: R5 [C3] — завершение приложения

    /// A: пользователь выбрал RU. Возвращает готовое окружение.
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
        h.apps.liveBundleIDs = ["com.a"]        // второй экземпляр ещё жив

        h.engine.appTerminated(appA)

        #expect(h.engine.memory[appA.key] == ru.id)
    }

    @Test func terminateCurrentClearsCurrentKey() {
        let h = harnessWithRememberedA()

        h.engine.appTerminated(appA)
        h.clock.advance(by: .milliseconds(60))
        h.userSwitches(to: en.id)               // активного приложения нет

        #expect(h.engine.memory.isEmpty)
    }

    // MARK: R3 — неудачный select

    @Test func failedSelectDropsEntryAndClearsPending() {
        let h = harnessWithRememberedA()
        h.engine.appActivated(appB)             // select(en)
        h.deliverNotification()
        h.clock.advance(by: .milliseconds(60))
        h.sources.selectResult = false          // RU отключили в системе

        h.engine.appActivated(appA)             // select(ru) не удался

        #expect(h.engine.memory[appA.key] == nil)

        // pending не должен остаться висеть и проглотить выбор пользователя.
        h.clock.advance(by: .milliseconds(60))
        h.userSwitches(to: ru.id)
        #expect(h.engine.memory[appA.key] == ru.id)
    }

    // MARK: R6 [C8] — изменился список включённых источников

    @Test func disabledSourcesPurgedFromMemory() {
        let h = harnessWithRememberedA()
        #expect(h.engine.memory[appA.key] == ru.id)

        h.sources.enabledList = [en]            // RU выключили
        h.engine.enabledSourcesChanged()

        #expect(h.engine.availableSources == [en])
        #expect(h.engine.memory.isEmpty)
    }

    @Test func missingDefaultFallsBackToCurrent() {
        let h = Harness(enabled: [en, ru], current: en.id, savedDefault: ru.id)
        h.engine.start(frontmost: nil)
        #expect(h.engine.defaultSourceID == ru.id)

        h.sources.enabledList = [en, de]        // RU, он же дефолт, пропал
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

    // MARK: R7 — запуск

    @Test func startRecordsFrontmostWithoutSwitching() {
        let h = Harness(current: ru.id, savedDefault: en.id)

        h.engine.start(frontmost: appA)

        #expect(h.sources.selectCalls.isEmpty)
        #expect(h.engine.memory == [appA.key: ru.id])
        #expect(h.engine.currentSource == ru)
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

    // MARK: Модель чтения для окна настроек

    @Test func rememberedListsEntriesSortedByKey() {
        let h = Harness(enabled: [en, ru, de], current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)
        // B запоминаем раньше A, чтобы порядок вставки не совпал с порядком ключей.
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
        h.engine.appActivated(appB)             // уходим из A
        h.deliverNotification()
        h.clock.advance(by: .milliseconds(60))
        h.engine.forget(key: appA.key)

        h.engine.appActivated(appA)             // вернулись: запись забыта, нужен дефолт

        #expect(h.sources.selectCalls.last == en.id)
    }

    // MARK: R8 — смена дефолта

    @Test func setDefaultPersists() {
        let h = Harness(current: en.id, savedDefault: en.id)
        h.engine.start(frontmost: nil)

        h.engine.setDefault(ru.id)

        #expect(h.engine.defaultSourceID == ru.id)
        #expect(h.store.defaultSourceID == ru.id)
    }
}
