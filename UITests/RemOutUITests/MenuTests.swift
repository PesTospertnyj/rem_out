import XCTest

/// U1–U2: меню в строке меню и открытие окна настроек из него.
final class MenuTests: RemOutUITestCase {

    /// Открывает меню кликом по значку RemOut в строке меню.
    private func openStatusMenu() {
        let item = waitFor(app.statusItems.firstMatch, "Нет значка RemOut в строке меню")
        item.click()
    }

    // U1
    func testSettingsWindowOpensViaStatusMenu() throws {
        launch(openSettings: false)
        XCTAssertFalse(settingsWindow.exists, "Окно не должно открываться само")

        openStatusMenu()
        waitFor(app.menuItems["Настройки…"]).click()

        waitFor(settingsWindow, "Окно настроек не открылось из меню")
    }

    // U2
    func testShortStatusMenuHasOnlyThreeItems() throws {
        launch(openSettings: false)
        openStatusMenu()

        let current = app.menuItems.matching(NSPredicate(format: "title BEGINSWITH 'Текущая:'")).firstMatch
        waitFor(current, "Нет пункта «Текущая: …»")
        XCTAssertTrue(app.menuItems["Настройки…"].exists)
        XCTAssertTrue(app.menuItems["Выход"].exists)

        // Всё остальное переехало в окно настроек.
        XCTAssertFalse(app.menuItems["Раскладка по умолчанию"].exists, "Picker должен переехать в окно")
        XCTAssertFalse(app.menuItems["Запускать при входе"].exists, "Тоггл автозапуска должен переехать в окно")
        XCTAssertFalse(app.menuItems["Открыть настройки клавиатуры…"].exists, "Подсказка должна переехать в окно")
    }
}
