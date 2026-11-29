import Observation
import os

private let log = Logger(subsystem: "com.local.RemOut", category: "layout")

/// Вся логика «раскладка для каждого приложения». Не знает про AppKit/Carbon:
/// системные зависимости и время приходят через init.
@MainActor
@Observable
public final class LayoutEngine {
    public private(set) var currentSource: InputSource?
    public private(set) var availableSources: [InputSource] = []
    public private(set) var defaultSourceID: String?

    /// bundle ID (или "pid:<n>") → ID источника ввода. Только в памяти.
    internal private(set) var memory: [String: String] = [:]

    /// Запомненные приложения для окна настроек, отсортированные по ключу.
    public var remembered: [RememberedApp] {
        memory
            .map { RememberedApp(key: $0.key, sourceID: $0.value) }
            .sorted { $0.key < $1.key }
    }

    /// Забыть запомненную раскладку приложения («Забыть» в окне настроек).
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

    /// Окно после смены приложения, в котором запись в `memory` запрещена (debounce).
    private static let writeSuppression: Duration = .milliseconds(50)
    /// Сколько ждём уведомление о нашем собственном переключении.
    private static let pendingTimeout: Duration = .milliseconds(500)

    private struct Pending {
        let id: String
        let deadline: ContinuousClock.Instant
    }

    @ObservationIgnored private var currentAppKey: String?
    @ObservationIgnored private var writeSuppressedUntil: ContinuousClock.Instant?
    @ObservationIgnored private var pending: Pending?

    /// R7: загружаем источники и дефолт; для приложения на переднем плане
    /// запоминаем текущую раскладку, ничего не переключая.
    public func start(frontmost: AppIdentity?) {
        availableSources = sources.enabled()
        currentSource = sources.current()
        reconcileDefault(candidate: store.defaultSourceID)

        if let app = frontmost, !isOwn(app) {
            currentAppKey = app.key
            if let id = currentSource?.id { memory[app.key] = id }
        }
    }

    /// R8: пользователь выбрал дефолт в меню.
    public func setDefault(_ id: String) {
        defaultSourceID = id
        store.defaultSourceID = id
    }

    /// R5: приложение закрылось. Запись по bundle ID живёт, пока есть другие экземпляры.
    public func appTerminated(_ app: AppIdentity) {
        if let bundleID = app.bundleID,
           runningApps.hasLiveInstance(bundleID: bundleID, excludingPID: app.pid) {
            return
        }
        memory[app.key] = nil
        if currentAppKey == app.key { currentAppKey = nil }
    }

    /// R6: изменился список включённых в системе источников.
    public func enabledSourcesChanged() {
        availableSources = sources.enabled()
        currentSource = sources.current()
        let valid = Set(availableSources.map(\.id))
        memory = memory.filter { valid.contains($0.value) }
        reconcileDefault(candidate: defaultSourceID)
    }

    /// Дефолт всегда указывает на доступный источник (если он вообще есть):
    /// иначе текущая раскладка, иначе первая из доступных [C8].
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
        if isOwn(app) { return }
        currentAppKey = app.key
        writeSuppressedUntil = now() + Self.writeSuppression
        restore()
    }

    /// R3: переключаем на запомненную раскладку приложения или на дефолтную.
    private func restore() {
        guard let key = currentAppKey,
              let target = memory[key] ?? defaultSourceID,
              target != sources.current()?.id
        else { return }
        pending = Pending(id: target, deadline: now() + Self.pendingTimeout)
        log.debug("restore \(key, privacy: .public) -> \(target, privacy: .public)")
        if !sources.select(id: target) {
            // Раскладку отключили или она недоступна: забываем её и не ждём уведомления.
            log.error("select failed for \(target, privacy: .public), dropping entry")
            pending = nil
            memory[key] = nil
        }
    }

    /// R4: пришло уведомление о смене раскладки.
    public func selectedSourceChanged() {
        let source = sources.current()
        currentSource = source

        // Своё переключение: гасим только если ID совпал и срок не истёк.
        if let p = pending {
            pending = nil
            if source?.id == p.id, now() < p.deadline {
                log.debug("ignored own switch to \(p.id, privacy: .public)")
                return
            }
        }

        // Debounce: сразу после смены приложения ничего не записываем.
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
