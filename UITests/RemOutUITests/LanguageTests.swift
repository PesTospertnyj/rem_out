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
}
