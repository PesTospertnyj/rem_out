import XCTest

/// U4–U5: вкладка «Основные».
final class GeneralTests: RemOutUITestCase {

    // U4
    func testDefaultLayoutPickerListsAvailableSourcesAndChanges() throws {
        launch()
        let picker = waitFor(element("settings.default-layout"))
        XCTAssertEqual(picker.value as? String, "U.S.", "Дефолтом должна стать текущая раскладка")

        picker.click()
        XCTAssertTrue(app.menuItems["U.S."].waitForExistence(timeout: Self.timeout))
        XCTAssertTrue(app.menuItems["Русская"].exists)
        app.menuItems["Русская"].click()

        XCTAssertEqual(picker.value as? String, "Русская")
    }

    // U5
    func testLoginToggleSwitches() throws {
        launch()
        let toggle = waitFor(element("settings.login-toggle"))
        XCTAssertFalse(isOn(toggle))

        toggle.click()
        XCTAssertTrue(isOn(toggle), "Переключатель не включился")

        toggle.click()
        XCTAssertFalse(isOn(toggle), "Переключатель не выключился")
    }

    func testNoApprovalHintByDefault() throws {
        launch()
        waitFor(element("settings.login-toggle"))

        XCTAssertFalse(element("settings.login-approval-hint").exists)
    }

    func testLoginRequiresApprovalShowsHint() throws {
        launch(extraArguments: ["--login-status=requiresApproval"])

        waitFor(element("settings.login-approval-hint"), "Нет подсказки про разрешение в «Объектах входа»")
    }

    func testKeyboardSettingsWarningIsShown() throws {
        launch()

        let warning = waitFor(element("settings.keyboard-warning"), "Нет предупреждения про системную опцию")
        XCTAssertTrue(text(of: warning).contains("источник ввода документа"),
                      "Текст предупреждения: «\(text(of: warning))»")
        waitFor(app.buttons["Открыть настройки клавиатуры…"])
    }
}
