import Foundation
import Testing
@testable import RemOut
@testable import RemOutCore

@Suite("Localizer")
struct LocalizerTests {

    private static let resources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("Resources/Localization")

    private func table(_ language: AppLanguage) throws -> [String: String] {
        let url = Self.resources.appendingPathComponent("\(language.rawValue).lproj/Localizable.strings")
        return try #require(NSDictionary(contentsOf: url) as? [String: String], "Не читается \(url.path)")
    }

    /// Everything after a `%`, e.g. `@` or `d`; a translation must keep the same placeholders.
    private func placeholders(_ value: String) -> [String] {
        value.matches(of: /%[0-9$]*[@dfsS]/).map { String($0.output) }
    }

    @Test(arguments: AppLanguage.allCases.filter { $0 != .english })
    func tableHasTheSameKeysAsEnglish(language: AppLanguage) throws {
        let english = try table(.english)
        let other = try table(language)

        #expect(Set(other.keys) == Set(english.keys))
    }

    @Test(arguments: AppLanguage.allCases.filter { $0 != .english })
    func tableKeepsFormatPlaceholders(language: AppLanguage) throws {
        let english = try table(.english)
        let other = try table(language)

        for (key, value) in english {
            #expect(placeholders(other[key] ?? "") == placeholders(value), "Ключ \(key)")
        }
    }

    @Test(arguments: [
        (AppLanguage.english, "General"),
        (.ukrainian, "Загальні"),
        (.russian, "Основные"),
    ])
    func looksUpStringsInTheChosenLanguage(language: AppLanguage, expected: String) {
        let l10n = Localizer(language: language, resourcesURL: Self.resources)

        #expect(l10n("settings.section.general") == expected)
    }

    @Test func substitutesArguments() {
        let l10n = Localizer(language: .ukrainian, resourcesURL: Self.resources)

        #expect(l10n("menu.current", "U.S.") == "Поточна: U.S.")
    }
}
