import Observation
import os

private let log = Logger(subsystem: "com.local.RemOut", category: "layout")

/// Per-app layout memory. Platform dependencies and the clock are injected to keep it unit-testable.
@MainActor
@Observable
public final class LayoutEngine {
    public private(set) var currentSource: InputSource?
    public private(set) var availableSources: [InputSource] = []
    public private(set) var defaultSourceID: String?

    /// Keyed by bundle ID, or "pid:<n>" when the app has none. Never persisted.
    internal private(set) var memory: [String: String] = [:]

    public var remembered: [RememberedApp] {
        memory
            .map { RememberedApp(key: $0.key, sourceID: $0.value) }
            .sorted { $0.key < $1.key }
    }

    public func forget(key: String) {
        memory[key] = nil
    }

    @ObservationIgnored private let sources: InputSourceProvider
    @ObservationIgnored private let runningApps: RunningAppsQuery
    @ObservationIgnored private let store: SettingsStore
    @ObservationIgnored private let ownBundleID: String?
    @ObservationIgnored private let now: () -> ContinuousClock.Instant

    public init(
        sources: InputSourceProvider,
        runningApps: RunningAppsQuery,
        store: SettingsStore,
        ownBundleID: String?,
        now: @escaping () -> ContinuousClock.Instant = { .now }
    ) {
        self.sources = sources
        self.runningApps = runningApps
        self.store = store
        self.ownBundleID = ownBundleID
        self.now = now
    }

    /// Layout notifications right after an app switch are not user choices.
    private static let writeSuppression: Duration = .milliseconds(50)
    /// How long to wait for the notification caused by our own select.
    private static let pendingTimeout: Duration = .milliseconds(500)

    private struct Pending {
        let id: String
        let deadline: ContinuousClock.Instant
    }

    @ObservationIgnored private var currentAppKey: String?
    @ObservationIgnored private var writeSuppressedUntil: ContinuousClock.Instant?
    @ObservationIgnored private var pending: Pending?

    /// The frontmost app is treated like any activation: a layout is remembered only after the user picks one.
    public func start(frontmost: AppIdentity?) {
        availableSources = sources.enabled()
        currentSource = sources.current()
        reconcileDefault(candidate: store.defaultSourceID)

        if let frontmost { appActivated(frontmost) }
    }

    public func setDefault(_ id: String) {
        defaultSourceID = id
        store.defaultSourceID = id
    }

    /// The entry for a bundle ID survives as long as another instance is running.
    public func appTerminated(_ app: AppIdentity) {
        if let bundleID = app.bundleID,
           runningApps.hasLiveInstance(bundleID: bundleID, excludingPID: app.pid) {
            return
        }
        memory[app.key] = nil
        if currentAppKey == app.key { currentAppKey = nil }
    }

    public func enabledSourcesChanged() {
        availableSources = sources.enabled()
        currentSource = sources.current()
        let valid = Set(availableSources.map(\.id))
        memory = memory.filter { valid.contains($0.value) }
        reconcileDefault(candidate: defaultSourceID)
    }

    private func reconcileDefault(candidate: String?) {
        if let candidate, availableSources.contains(where: { $0.id == candidate }) {
            defaultSourceID = candidate
            return
        }
        let fallback = availableSources.first { $0.id == currentSource?.id }?.id
            ?? availableSources.first?.id
        defaultSourceID = fallback
        store.defaultSourceID = fallback
    }

    private func isOwn(_ app: AppIdentity) -> Bool {
        ownBundleID != nil && app.bundleID == ownBundleID
    }

    public func appActivated(_ app: AppIdentity) {
        if isOwn(app) {
            // Layout changes made while our own window is active belong to no other app.
            currentAppKey = nil
            return
        }
        currentAppKey = app.key
        writeSuppressedUntil = now() + Self.writeSuppression
        restore()
    }

    private func restore() {
        guard let key = currentAppKey,
              let target = memory[key] ?? defaultSourceID,
              target != sources.current()?.id
        else { return }
        pending = Pending(id: target, deadline: now() + Self.pendingTimeout)
        log.debug("restore \(key, privacy: .public) -> \(target, privacy: .public)")
        if !sources.select(id: target) {
            // Likely disabled in the system: drop the entry and don't wait for a notification.
            log.error("select failed for \(target, privacy: .public), dropping entry")
            pending = nil
            memory[key] = nil
        }
    }

    public func selectedSourceChanged() {
        let source = sources.current()
        currentSource = source

        // Swallow only our own switch: the ID must match and the timeout must not have passed.
        if let p = pending {
            pending = nil
            if source?.id == p.id, now() < p.deadline {
                log.debug("ignored own switch to \(p.id, privacy: .public)")
                return
            }
        }

        if let until = writeSuppressedUntil, now() < until {
            log.debug("ignored change inside debounce window")
            return
        }

        guard let key = currentAppKey, let id = source?.id else { return }
        if memory[key] == id { return }
        memory[key] = id
        log.debug("remembered \(key, privacy: .public) = \(id, privacy: .public)")
    }
}
