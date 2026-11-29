import XCTest

/// U6–U9: вкладка «Внешний вид» (значок в строке меню и иконка приложения).
final class AppearanceTests: RemOutUITestCase {

    private let approvedMenu = ["M1", "M2", "M4"]
    private let approvedApp = ["A2", "A3", "A7", "A8", "A10"]

    private func openAppearance() {
        launch()
        waitFor(settingsWindow)
        openSection("appearance", title: "Внешний вид")
    }

    private func isSelected(_ id: String) -> Bool {
        (element(id).value as? String) == "selected"
    }

    private func expectSelected(_ id: String, _ expected: Bool, file: StaticString = #filePath, line: UInt = #line) {
        waitUntil("\(id) должен быть \(expected ? "выбран" : "не выбран")", file: file, line: line) {
            self.isSelected(id) == expected
        }
    }

    // U6
    func testAppearanceOffersOnlyApprovedIcons() throws {
        openAppearance()

        for id in approvedMenu { waitFor(element("appearance.menu.\(id)"), "Нет значка меню \(id)") }
        for id in approvedApp { waitFor(element("appearance.app.\(id)"), "Нет иконки приложения \(id)") }

        // Остальные варианты из макета не одобрены и в приложение не попали.
        for id in ["M3", "M5", "M6", "M7", "M8", "M9", "M10"] {
            XCTAssertFalse(element("appearance.menu.\(id)").exists, "\(id) не должен быть в списке")
        }
        for id in ["A1", "A4", "A5", "A6", "A9"] {
            XCTAssertFalse(element("appearance.app.\(id)").exists, "\(id) не должен быть в списке")
        }
    }

    // U7
    func testSelectingIconsMarksThemSelected() throws {
        openAppearance()
        waitFor(element("appearance.menu.M1"))

        // По умолчанию: значок M1 и вшитая иконка A2.
        expectSelected("appearance.menu.M1", true)
        expectSelected("appearance.app.A2", true)

        element("appearance.menu.M2").click()
        expectSelected("appearance.menu.M2", true)
        expectSelected("appearance.menu.M1", false)

        element("appearance.app.A3").click()
        expectSelected("appearance.app.A3", true)
        expectSelected("appearance.app.A2", false)
    }

    // U8
    func testResetRestoresBundledIcon() throws {
        openAppearance()
        waitFor(element("appearance.app.A3")).click()
        expectSelected("appearance.app.A3", true)

        waitFor(element("appearance.reset")).click()

        expectSelected("appearance.app.A2", true)
        expectSelected("appearance.app.A3", false)
        XCTAssertFalse(element("appearance.error").exists)
    }

    // U9
    func testAppearanceSelectionSurvivesRelaunch() throws {
        openAppearance()
        waitFor(element("appearance.app.A3")).click()
        element("appearance.menu.M4").click()
        expectSelected("appearance.app.A3", true)
        expectSelected("appearance.menu.M4", true)

        relaunch()
        waitFor(settingsWindow)
        openSection("appearance", title: "Внешний вид")

        waitFor(element("appearance.app.A3"))
        expectSelected("appearance.app.A3", true)
        expectSelected("appearance.menu.M4", true)
        expectSelected("appearance.app.A2", false)
        expectSelected("appearance.menu.M1", false)
    }
}
