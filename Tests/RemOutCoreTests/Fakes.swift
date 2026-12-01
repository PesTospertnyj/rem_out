import Foundation
@testable import RemOutCore

@MainActor
final class FakeInputSources: InputSourceProvider {
    var enabledList: [InputSource]
    var currentID: String?
    var selectResult = true
    private(set) var selectCalls: [String] = []

    init(enabled: [InputSource], currentID: String?) {
        self.enabledList = enabled
        self.currentID = currentID
    }

    func current() -> InputSource? {
        enabledList.first { $0.id == currentID }
    }

    func enabled() -> [InputSource] { enabledList }

    /// Like the system, it changes the current layout without sending a notification;
    /// tests deliver that themselves via `engine.selectedSourceChanged()`.
    func select(id: String) -> Bool {
        selectCalls.append(id)
        guard selectResult else { return false }
        currentID = id
        return true
    }
}

@MainActor
final class FakeRunningApps: RunningAppsQuery {
    var liveBundleIDs: Set<String> = []

    func hasLiveInstance(bundleID: String, excludingPID: Int32) -> Bool {
        liveBundleIDs.contains(bundleID)
    }
}

@MainActor
final class InMemoryStore: SettingsStore {
    var defaultSourceID: String?
    init(defaultSourceID: String? = nil) { self.defaultSourceID = defaultSourceID }
}

@MainActor
final class InMemoryAppearanceStore: AppearanceStore {
    var menuIconID: String?
    var appIconID: String?
    init(menuIconID: String? = nil, appIconID: String? = nil) {
        self.menuIconID = menuIconID
        self.appIconID = appIconID
    }
}

@MainActor
final class InMemoryLanguageStore: LanguageStore {
    var languageCode: String?
    init(languageCode: String? = nil) { self.languageCode = languageCode }
}

@MainActor
final class RecordingIconApplier: IconApplier {
    private(set) var dockCalls: [AppIconAction] = []
    private(set) var finderCalls: [AppIconAction] = []
    var finderSucceeds = true

    func setDockIcon(_ action: AppIconAction) { dockCalls.append(action) }

    func setFinderIcon(_ action: AppIconAction) -> Bool {
        finderCalls.append(action)
        return finderSucceeds
    }
}

@MainActor
final class FakeInputOption: SystemInputOptionReading {
    var isOn: Bool?
    init(isOn: Bool?) { self.isOn = isOn }

    func isPerDocumentSwitchingOn() -> Bool? { isOn }
}

@MainActor
final class FakeClock {
    private let base = ContinuousClock.now
    private var offset: Duration = .zero

    func now() -> ContinuousClock.Instant { base + offset }
    func advance(by d: Duration) { offset += d }
}

@MainActor
final class FakeLoginService: LoginService {
    var status: LoginStatus = .notRegistered
    var registerError: Error?
    var statusAfterRegister: LoginStatus = .enabled
    private(set) var registerCalls = 0
    private(set) var unregisterCalls = 0
    private(set) var openSettingsCalls = 0

    func register() throws {
        registerCalls += 1
        if let registerError { throw registerError }
        status = statusAfterRegister
    }

    func unregister() throws {
        unregisterCalls += 1
        status = .notRegistered
    }

    func openSystemSettings() { openSettingsCalls += 1 }
}

@MainActor
final class FakeUpdater: Updater {
    var automaticallyChecks = true
    var checkInterval: TimeInterval = UpdateInterval.daily.seconds
    var onUpdateFound: ((String) -> Void)?
    var onSessionEnded: (() -> Void)?
    private(set) var checkCalls = 0

    func checkForUpdates() { checkCalls += 1 }
}

let en = InputSource(id: "com.apple.keylayout.US", name: "U.S.")
let ru = InputSource(id: "com.apple.keylayout.Russian", name: "Russian")
let de = InputSource(id: "com.apple.keylayout.German", name: "German")

@MainActor
final class Harness {
    let sources: FakeInputSources
    let apps = FakeRunningApps()
    let store: InMemoryStore
    let clock = FakeClock()
    let engine: LayoutEngine

    init(
        enabled: [InputSource] = [en, ru],
        current: String? = en.id,
        savedDefault: String? = en.id
    ) {
        sources = FakeInputSources(enabled: enabled, currentID: current)
        store = InMemoryStore(defaultSourceID: savedDefault)
        let clock = self.clock
        engine = LayoutEngine(
            sources: sources,
            runningApps: apps,
            store: store,
            ownBundleID: "io.github.pestospertnyj.RemOut",
            now: { clock.now() }
        )
    }

    func userSwitches(to id: String) {
        sources.currentID = id
        engine.selectedSourceChanged()
    }

    func deliverNotification() { engine.selectedSourceChanged() }
}

let appA = AppIdentity(bundleID: "com.a", pid: 100)
let appB = AppIdentity(bundleID: "com.b", pid: 200)
