import XCTest

/// Launches build/RemOut-UITest.app (`make app-uitest`), which runs with fakes instead of system adapters.
class RemOutUITestCase: XCTestCase {
    var app: XCUIApplication!
    private(set) var suite = ""

    static let timeout: TimeInterval = 10

    var projectRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
        suite = "io.github.pestospertnyj.RemOut.UITest.\(UUID().uuidString)"
    }

    override func tearDownWithError() throws {
        app?.terminate()
        UserDefaults().removePersistentDomain(forName: suite)
    }

    @discardableResult
    func launch(openSettings: Bool = true, extraArguments: [String] = []) -> XCUIApplication {
        let url = projectRoot.appendingPathComponent("build/RemOut-UITest.app")
        let app = XCUIApplication(url: url)
        // Russian by default, so the Russian assertions hold on any machine; pass another one in extraArguments.
        var arguments = ["--ui-testing", "--defaults-suite=\(suite)", "--system-language=ru"]
        if openSettings { arguments.append("--open-settings") }
        app.launchArguments = arguments + extraArguments
        app.launch()
        self.app = app
        return app
    }

    func relaunch(openSettings: Bool = true, extraArguments: [String] = []) {
        app.terminate()
        launch(openSettings: openSettings, extraArguments: extraArguments)
    }

    func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    var settingsWindow: XCUIElement { app.windows["RemOut"] }

    /// macOS reports switch values sometimes as a number, sometimes as the string "0"/"1".
    func isOn(_ element: XCUIElement) -> Bool {
        if let number = element.value as? NSNumber { return number.boolValue }
        return (element.value as? String) == "1"
    }

    /// A staticText's text lives in `value` on macOS; `label` is often empty.
    func text(of element: XCUIElement) -> String {
        let value = element.value as? String ?? ""
        return value.isEmpty ? element.label : value
    }

    func openSection(_ section: String, title: String) {
        waitFor(element("settings.sidebar.\(section)")).click()
        let heading = element("settings.title")
        let appeared = NSPredicate { _, _ in self.text(of: heading) == title }
        let expectation = XCTNSPredicateExpectation(predicate: appeared, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: Self.timeout), .completed,
                       "Открылась не та вкладка: ждали «\(title)», видим «\(text(of: heading))»")
    }

    func waitUntil(_ message: @autoclosure () -> String, file: StaticString = #filePath, line: UInt = #line,
                   _ condition: @escaping () -> Bool) {
        let predicate = NSPredicate { _, _ in condition() }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: Self.timeout), .completed,
                       message(), file: file, line: line)
    }

    @discardableResult
    func waitFor(_ element: XCUIElement, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        XCTAssertTrue(element.waitForExistence(timeout: Self.timeout),
                      message.isEmpty ? "Не появился элемент: \(element)" : message,
                      file: file, line: line)
        return element
    }
}
