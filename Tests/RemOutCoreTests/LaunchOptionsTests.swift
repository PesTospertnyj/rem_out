import Testing
@testable import RemOutCore

@Suite("LaunchOptions")
struct LaunchOptionsTests {

    @Test func emptyArgumentsAreProductionDefaults() {
        let o = LaunchOptions(arguments: ["/Applications/RemOut.app/Contents/MacOS/RemOut"])

        #expect(!o.uiTesting)
        #expect(!o.openSettings)
        #expect(o.loginStatus == .notRegistered)
        #expect(o.defaultsSuite == nil)
        #expect(o.updateAvailable == nil)
    }

    @Test func parsesUITestingFlag() {
        let o = LaunchOptions(arguments: ["RemOut", "--ui-testing"])

        #expect(o.uiTesting)
        #expect(!o.openSettings)
    }

    @Test func parsesUpdateAvailable() {
        let o = LaunchOptions(arguments: ["RemOut", "--update-available=1.2.3"])

        #expect(o.updateAvailable == "1.2.3")
    }

    @Test func parsesOpenSettings() {
        let o = LaunchOptions(arguments: ["RemOut", "--open-settings"])

        #expect(o.openSettings)
        #expect(!o.uiTesting)
    }

    @Test(arguments: [
        ("enabled", LoginStatus.enabled),
        ("notRegistered", LoginStatus.notRegistered),
        ("requiresApproval", LoginStatus.requiresApproval),
        ("notFound", LoginStatus.notFound),
    ])
    func parsesLoginStatus(raw: String, expected: LoginStatus) {
        let o = LaunchOptions(arguments: ["RemOut", "--login-status=\(raw)"])

        #expect(o.loginStatus == expected)
    }

    @Test func invalidLoginStatusKeepsDefault() {
        let o = LaunchOptions(arguments: ["RemOut", "--login-status=banana"])

        #expect(o.loginStatus == .notRegistered)
    }

    @Test func parsesDefaultsSuite() {
        let o = LaunchOptions(arguments: ["RemOut", "--defaults-suite=io.github.pestospertnyj.RemOut.UITest.run1"])

        #expect(o.defaultsSuite == "io.github.pestospertnyj.RemOut.UITest.run1")
    }

    @Test func emptySuiteNameIsIgnored() {
        let o = LaunchOptions(arguments: ["RemOut", "--defaults-suite="])

        #expect(o.defaultsSuite == nil)
    }

    @Test func unknownArgumentsAreIgnored() {
        let o = LaunchOptions(arguments: ["RemOut", "-NSDocumentRevisionsDebugMode", "YES", "--ui-testing"])

        #expect(o.uiTesting)
    }
}

@Suite("LaunchOptions: appearance")
struct LaunchOptionsAppearanceTests {

    @Test func appearanceIsNotOverriddenByDefault() {
        #expect(LaunchOptions(arguments: ["RemOut"]).appearance == nil)
    }

    @Test(arguments: [("light", AppearanceOverride.light), ("dark", AppearanceOverride.dark)])
    func parsesAppearance(raw: String, expected: AppearanceOverride) {
        let o = LaunchOptions(arguments: ["RemOut", "--appearance=\(raw)"])

        #expect(o.appearance == expected)
    }

    @Test func invalidAppearanceIsIgnored() {
        let o = LaunchOptions(arguments: ["RemOut", "--appearance=purple"])

        #expect(o.appearance == nil)
    }
}

@Suite("LaunchOptions: late seed")
struct LaunchOptionsSeedLateTests {

    @Test func lateSeedIsOffByDefault() {
        #expect(!LaunchOptions(arguments: ["RemOut"]).seedLate)
    }

    @Test func parsesLateSeed() {
        #expect(LaunchOptions(arguments: ["RemOut", "--seed-late"]).seedLate)
    }
}

@Suite("LaunchOptions: per-document input")
struct LaunchOptionsPerDocumentInputTests {

    @Test func optionIsOffByDefault() {
        #expect(LaunchOptions(arguments: ["RemOut"]).perDocumentInput == .off)
    }

    @Test(arguments: [
        ("on", PerDocumentInputOverride.on),
        ("off", PerDocumentInputOverride.off),
        ("later", PerDocumentInputOverride.later),
    ])
    func parsesPerDocumentInput(raw: String, expected: PerDocumentInputOverride) {
        let o = LaunchOptions(arguments: ["RemOut", "--per-document-input=\(raw)"])

        #expect(o.perDocumentInput == expected)
    }

    @Test func invalidValueKeepsDefault() {
        let o = LaunchOptions(arguments: ["RemOut", "--per-document-input=maybe"])

        #expect(o.perDocumentInput == .off)
    }
}

@Suite("LaunchOptions: system language")
struct LaunchOptionsSystemLanguageTests {

    @Test func systemLanguageIsNotOverriddenByDefault() {
        #expect(LaunchOptions(arguments: ["RemOut"]).systemLanguage == nil)
    }

    @Test func parsesSystemLanguage() {
        let o = LaunchOptions(arguments: ["RemOut", "--system-language=uk"])

        #expect(o.systemLanguage == "uk")
    }

    @Test func emptySystemLanguageIsIgnored() {
        let o = LaunchOptions(arguments: ["RemOut", "--system-language="])

        #expect(o.systemLanguage == nil)
    }
}
