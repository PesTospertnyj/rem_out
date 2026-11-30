import XCTest

final class UpdatesTests: RemOutUITestCase {

    private func openStatusMenu() {
        waitFor(app.statusItems.firstMatch, "Нет значка RemOut в строке меню").click()
    }

    func testIntervalDefaultsToDailyAndCanBeSetToNever() throws {
        launch()
        let picker = waitFor(element("settings.update-interval"))
        XCTAssertEqual(picker.value as? String, "Раз в день")

        picker.click()
        for title in ["Раз в день", "Раз в неделю", "Раз в месяц", "Никогда"] {
            XCTAssertTrue(app.menuItems[title].waitForExistence(timeout: Self.timeout), "Нет варианта «\(title)»")
        }
        app.menuItems["Никогда"].click()

        XCTAssertEqual(picker.value as? String, "Никогда")
    }

    func testCheckButtonStartsACheck() throws {
        launch()
        waitFor(app.buttons["Проверить обновления…"]).click()

        openStatusMenu()

        waitFor(app.menuItems["Доступна версия 9.9.9…"], "Проверка не дошла до обновления")
    }

    func testMenuRemindsAboutAFoundUpdate() throws {
        launch(openSettings: false, extraArguments: ["--update-available=1.2.3"])

        openStatusMenu()

        waitFor(app.menuItems["Доступна версия 1.2.3…"], "Нет напоминания об обновлении в меню")
    }

    func testMenuHasNoReminderWithoutAnUpdate() throws {
        launch(openSettings: false)

        openStatusMenu()

        waitFor(app.menuItems["Настройки…"])
        XCTAssertFalse(app.menuItems.matching(NSPredicate(format: "title BEGINSWITH 'Доступна версия'")).firstMatch.exists)
    }
}
