import XCTest

final class GeneralTests: RemOutUITestCase {

    func testDefaultLayoutPickerListsAvailableSourcesAndChanges() throws {
        launch()
        let picker = waitFor(element("settings.default-layout"))
        XCTAssertEqual(picker.value as? String, "U.S.", "Дефолтом должна стать текущая раскладка")

        picker.click()
        XCTAssertTrue(app.menuItems["U.S."].waitForExistence(timeout: Self.timeout))
        XCTAssertTrue(app.menuItems["Russian"].exists)
        app.menuItems["Russian"].click()

        XCTAssertEqual(picker.value as? String, "Russian")
    }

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

    func testKeyboardWarningHiddenWhenSystemOptionIsOff() throws {
        launch()
        waitFor(element("settings.login-toggle"))

        XCTAssertFalse(element("settings.keyboard-warning").waitForExistence(timeout: 2),
                       "Предупреждение видно, хотя системная опция выключена")
    }

    func testKeyboardWarningShownWhenSystemOptionIsOn() throws {
        launch(extraArguments: ["--per-document-input=on"])

        let warning = waitFor(element("settings.keyboard-warning"), "Нет предупреждения про системную опцию")
        XCTAssertTrue(text(of: warning).contains("источник ввода документа"),
                      "Текст предупреждения: «\(text(of: warning))»")
        waitFor(app.buttons["Открыть настройки клавиатуры…"])
    }

    func testKeyboardWarningAppearsAfterReturningToTheApp() throws {
        launch(extraArguments: ["--per-document-input=later"])
        waitFor(element("settings.login-toggle"))
        XCTAssertFalse(element("settings.keyboard-warning").exists, "Предупреждение видно до включения опции")

        // The option is switched on three seconds after launch, while the user is in System Settings.
        XCUIApplication(bundleIdentifier: "com.apple.finder").activate()
        sleep(5)
        app.activate()

        waitFor(element("settings.keyboard-warning"), "Предупреждение не появилось после возврата в приложение")
    }
}
