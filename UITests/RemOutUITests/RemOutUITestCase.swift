import XCTest

/// Общая основа UI-тестов: запускает тестовый бандл RemOut-UITest.app с изолированными настройками.
/// Бандл собирается `make app-uitest` и содержит подмены системных адаптеров (`--ui-testing`).
class RemOutUITestCase: XCTestCase {
    var app: XCUIApplication!
    /// Отдельный домен UserDefaults на каждый тест: настройки пользователя не затрагиваются.
    private(set) var suite = ""

    static let timeout: TimeInterval = 10

    private var projectRoot: URL {
        // .../UITests/RemOutUITests/RemOutUITestCase.swift → корень репозитория.
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
        suite = "com.local.RemOut.UITest.\(UUID().uuidString)"
    }

    override func tearDownWithError() throws {
        app?.terminate()
        UserDefaults().removePersistentDomain(forName: suite)
    }

    /// Запускает приложение. По умолчанию окно настроек открывается сразу.
    @discardableResult
    func launch(openSettings: Bool = true, extraArguments: [String] = []) -> XCUIApplication {
        let url = projectRoot.appendingPathComponent("build/RemOut-UITest.app")
        let app = XCUIApplication(url: url)
        var arguments = ["--ui-testing", "--defaults-suite=\(suite)"]
        if openSettings { arguments.append("--open-settings") }
        app.launchArguments = arguments + extraArguments
        app.launch()
        self.app = app
        return app
    }

    /// Перезапуск с теми же настройками (для проверки, что выбор пережил выход).
    func relaunch(openSettings: Bool = true, extraArguments: [String] = []) {
        app.terminate()
        launch(openSettings: openSettings, extraArguments: extraArguments)
    }

    /// Элемент любого типа по accessibilityIdentifier.
    func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    var settingsWindow: XCUIElement { app.windows["RemOut"] }

    /// Значение переключателя: macOS отдаёт его то числом, то строкой «0»/«1».
    func isOn(_ element: XCUIElement) -> Bool {
        if let number = element.value as? NSNumber { return number.boolValue }
        return (element.value as? String) == "1"
    }

    /// Текст элемента: у staticText на macOS он лежит в `value`, `label` часто пустой.
    func text(of element: XCUIElement) -> String {
        let value = element.value as? String ?? ""
        return value.isEmpty ? element.label : value
    }

    /// Переходит на вкладку окна настроек и ждёт её заголовок.
    func openSection(_ section: String, title: String) {
        waitFor(element("settings.sidebar.\(section)")).click()
        let heading = element("settings.title")
        let appeared = NSPredicate { _, _ in self.text(of: heading) == title }
        let expectation = XCTNSPredicateExpectation(predicate: appeared, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: Self.timeout), .completed,
                       "Открылась не та вкладка: ждали «\(title)», видим «\(text(of: heading))»")
    }

    /// Ждёт, пока условие станет истинным (интерфейс обновляется не мгновенно).
    func waitUntil(_ message: @autoclosure () -> String, file: StaticString = #filePath, line: UInt = #line,
                   _ condition: @escaping () -> Bool) {
        let predicate = NSPredicate { _, _ in condition() }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: Self.timeout), .completed,
                       message(), file: file, line: line)
    }

    /// Ждёт появления элемента и возвращает его, чтобы цепочки читались как сценарий.
    @discardableResult
    func waitFor(_ element: XCUIElement, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        XCTAssertTrue(element.waitForExistence(timeout: Self.timeout),
                      message.isEmpty ? "Не появился элемент: \(element)" : message,
                      file: file, line: line)
        return element
    }
}
