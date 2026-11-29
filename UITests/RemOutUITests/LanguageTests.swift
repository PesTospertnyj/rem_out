import XCTest

final class LanguageTests: RemOutUITestCase {

    private func assertHeading(_ expected: String, file: StaticString = #filePath, line: UInt = #line) {
        let heading = waitFor(element("settings.title"), file: file, line: line)
        waitUntil("Заголовок: ждали «\(expected)», видим «\(text(of: heading))»", file: file, line: line) {
            self.text(of: heading) == expected
        }
    }

    func testUkrainianSystemLanguageShowsUkrainianUI() throws {
        launch(extraArguments: ["--system-language=uk"])

        assertHeading("Загальні")
    }

    func testUnsupportedSystemLanguageFallsBackToEnglish() throws {
        launch(extraArguments: ["--system-language=de"])

        assertHeading("General")
    }

    func testStatusMenuFollowsTheSystemLanguage() throws {
        launch(openSettings: false, extraArguments: ["--system-language=en"])
        waitFor(app.statusItems.firstMatch, "Нет значка RemOut в строке меню").click()

        waitFor(app.menuItems["Settings…"])
        XCTAssertTrue(app.menuItems["Quit"].exists)
        let current = app.menuItems.matching(NSPredicate(format: "title BEGINSWITH 'Current:'")).firstMatch
        XCTAssertTrue(current.exists, "Нет пункта «Current: …»")
    }

    private func choose(_ item: XCUIElement, in picker: XCUIElement) {
        picker.click()
        waitFor(item).click()
    }

    private func systemItem(prefix: String) -> XCUIElement {
        app.menuItems.matching(NSPredicate(format: "title BEGINSWITH %@", prefix)).firstMatch
    }

    func testPickerShowsTheSystemChoiceByDefault() throws {
        launch(extraArguments: ["--system-language=uk"])

        let picker = waitFor(element("settings.language"), "Нет пикера языка")
        XCTAssertEqual(picker.value as? String, "Як у системі (Українська)")
    }

    func testPickingALanguageSwitchesWindowAndMenuImmediately() throws {
        launch(extraArguments: ["--system-language=en"])
        assertHeading("General")

        choose(app.menuItems["Українська"], in: waitFor(element("settings.language")))

        assertHeading("Загальні")
        waitFor(app.statusItems.firstMatch).click()
        waitFor(app.menuItems["Налаштування…"])
    }

    func testChosenLanguageSurvivesRelaunch() throws {
        launch(extraArguments: ["--system-language=en"])
        choose(app.menuItems["Українська"], in: waitFor(element("settings.language")))
        assertHeading("Загальні")

        relaunch(extraArguments: ["--system-language=en"])

        assertHeading("Загальні")
    }

    func testFollowingTheSystemAgainRestoresTheSystemLanguage() throws {
        launch(extraArguments: ["--system-language=en"])
        let picker = waitFor(element("settings.language"))
        choose(app.menuItems["Русский"], in: picker)
        assertHeading("Основные")

        choose(systemItem(prefix: "Как в системе"), in: picker)

        assertHeading("General")
    }
}
