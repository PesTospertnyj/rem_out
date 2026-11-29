import Testing
@testable import RemOutCore

@MainActor
@Suite("LanguageModel")
struct LanguageModelTests {

    @Test(arguments: [
        (["uk-UA"], AppLanguage.ukrainian),
        (["uk"], .ukrainian),
        (["ru"], .russian),
        (["ru_RU"], .russian),
        (["en-GB"], .english),
        (["de-DE"], .english),
        (["zh-Hans-CN"], .english),
        ([], .english),
    ])
    func resolvesFirstSystemLanguage(systemLanguages: [String], expected: AppLanguage) {
        #expect(LanguageModel.resolve(systemLanguages) == expected)
    }

    @Test func onlyTheFirstSystemLanguageCounts() {
        #expect(LanguageModel.resolve(["de-DE", "ru-RU"]) == .english)
    }

    @Test func followsTheSystemByDefault() {
        let model = LanguageModel(store: InMemoryLanguageStore(), systemLanguages: ["uk-UA"])

        #expect(model.selected == nil)
        #expect(model.system == .ukrainian)
        #expect(model.resolved == .ukrainian)
    }

    @Test func explicitChoiceBeatsTheSystem() {
        let model = LanguageModel(store: InMemoryLanguageStore(), systemLanguages: ["uk-UA"])

        model.select(.russian)

        #expect(model.selected == .russian)
        #expect(model.resolved == .russian)
    }

    @Test func choiceIsPersisted() {
        let store = InMemoryLanguageStore()
        let model = LanguageModel(store: store, systemLanguages: ["en"])

        model.select(.ukrainian)

        #expect(store.languageCode == "uk")
    }

    @Test func restoresStoredChoice() {
        let store = InMemoryLanguageStore(languageCode: "ru")

        let model = LanguageModel(store: store, systemLanguages: ["en"])

        #expect(model.selected == .russian)
        #expect(model.resolved == .russian)
    }

    @Test func unknownStoredCodeFallsBackToTheSystem() {
        let store = InMemoryLanguageStore(languageCode: "klingon")

        let model = LanguageModel(store: store, systemLanguages: ["uk"])

        #expect(model.selected == nil)
        #expect(model.resolved == .ukrainian)
    }

    @Test func selectingNilFollowsTheSystemAndClearsTheStore() {
        let store = InMemoryLanguageStore(languageCode: "ru")
        let model = LanguageModel(store: store, systemLanguages: ["uk"])

        model.select(nil)

        #expect(model.selected == nil)
        #expect(model.resolved == .ukrainian)
        #expect(store.languageCode == nil)
    }
}
