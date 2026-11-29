import Observation

public enum AppLanguage: String, CaseIterable, Sendable {
    case english = "en"
    case ukrainian = "uk"
    case russian = "ru"
}

/// Which language the UI speaks: the user's explicit choice, or the system's when none was made.
@MainActor
@Observable
public final class LanguageModel {
    /// `nil` means "follow the system".
    public private(set) var selected: AppLanguage?
    public let system: AppLanguage

    public var resolved: AppLanguage { selected ?? system }

    @ObservationIgnored private let store: LanguageStore

    public init(store: LanguageStore, systemLanguages: [String]) {
        self.store = store
        system = Self.resolve(systemLanguages)
        selected = store.languageCode.flatMap(AppLanguage.init(rawValue:))
    }

    public func select(_ language: AppLanguage?) {
        selected = language
        store.languageCode = language?.rawValue
    }

    /// Only the first system language counts: a user who lists `[de, ru]` gets English, not Russian.
    public static func resolve(_ systemLanguages: [String]) -> AppLanguage {
        // "uk-UA", "ru_RU" and "zh-Hans-CN" all start with the bare language code.
        let code = systemLanguages.first?.prefix { $0 != "-" && $0 != "_" }
        return code.flatMap { AppLanguage(rawValue: String($0)) } ?? .english
    }
}
