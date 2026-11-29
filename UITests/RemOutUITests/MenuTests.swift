import XCTest

final class MenuTests: RemOutUITestCase {

    private func openStatusMenu() {
        let item = waitFor(app.statusItems.firstMatch, "Нет значка RemOut в строке меню")
        item.click()
    }

    func testSettingsWindowOpensViaStatusMenu() throws {
        launch(openSettings: false)
        XCTAssertFalse(settingsWindow.exists, "Окно не должно открываться само")

        openStatusMenu()
        waitFor(app.menuItems["Настройки…"]).click()

        waitFor(settingsWindow, "Окно настроек не открылось из меню")
    }

    func testShortStatusMenuHasOnlyThreeItems() throws {
        launch(openSettings: false)
        openStatusMenu()

        let current = app.menuItems.matching(NSPredicate(format: "title BEGINSWITH 'Текущая:'")).firstMatch
        waitFor(current, "Нет пункта «Текущая: …»")
        XCTAssertTrue(app.menuItems["Настройки…"].exists)
        XCTAssertTrue(app.menuItems["Выход"].exists)

        XCTAssertFalse(app.menuItems["Раскладка по умолчанию"].exists, "Picker должен переехать в окно")
        XCTAssertFalse(app.menuItems["Запускать при входе"].exists, "Тоггл автозапуска должен переехать в окно")
        XCTAssertFalse(app.menuItems["Открыть настройки клавиатуры…"].exists, "Подсказка должна переехать в окно")
    }
}
