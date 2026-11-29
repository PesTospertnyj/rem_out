import XCTest

/// U3: боковая панель окна настроек.
final class SidebarTests: RemOutUITestCase {

    private let sections: [(id: String, title: String)] = [
        ("general", "Основные"),
        ("appearance", "Внешний вид"),
        ("apps", "Приложения"),
        ("about", "О программе"),
    ]

    func testSidebarShowsFourSectionsAndSwitches() throws {
        launch()
        waitFor(settingsWindow)

        for section in sections {
            waitFor(element("settings.sidebar.\(section.id)"), "Нет пункта «\(section.title)»")
        }
        for section in sections {
            openSection(section.id, title: section.title)
        }
    }

    func testOpensOnGeneralSection() throws {
        launch()
        let heading = waitFor(element("settings.title"))

        XCTAssertEqual(text(of: heading), "Основные")
    }
}
