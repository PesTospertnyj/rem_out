import Foundation
import Observation

public enum UpdateInterval: CaseIterable, Sendable {
    case daily, weekly, monthly, never

    public var seconds: TimeInterval {
        switch self {
        case .daily: 86_400
        case .weekly: 7 * 86_400
        case .monthly: 30 * 86_400
        case .never: 0
        }
    }

    /// Checking for `.never` is switched off, so the schedule is left unchanged.
    static let scheduled: [UpdateInterval] = [.daily, .weekly, .monthly]
}

@MainActor
@Observable
public final class UpdatesModel {
    public private(set) var interval: UpdateInterval
    /// Set while Sparkle has an update the user has not acted on, so the menu can remind about it.
    public private(set) var availableVersion: String?

    @ObservationIgnored private let updater: Updater

    public init(updater: Updater) {
        self.updater = updater
        self.interval = Self.interval(of: updater)
        updater.onUpdateFound = { [weak self] in self?.updateFound(version: $0) }
        updater.onSessionEnded = { [weak self] in self?.updateDismissed() }
    }

    public func select(_ interval: UpdateInterval) {
        if interval == .never {
            updater.automaticallyChecks = false
        } else {
            updater.checkInterval = interval.seconds
            updater.automaticallyChecks = true
        }
        self.interval = Self.interval(of: updater)
    }

    public func checkNow() {
        updater.checkForUpdates()
    }

    /// Public so that UI-test seeding can raise the reminder without a real updater.
    public func updateFound(version: String) {
        availableVersion = version
    }

    private func updateDismissed() {
        availableVersion = nil
    }

    /// An interval set by hand in `defaults` may not match a choice exactly, so it snaps to the closest one.
    private static func interval(of updater: Updater) -> UpdateInterval {
        guard updater.automaticallyChecks else { return .never }
        return UpdateInterval.scheduled.min {
            abs($0.seconds - updater.checkInterval) < abs($1.seconds - updater.checkInterval)
        } ?? .daily
    }
}
