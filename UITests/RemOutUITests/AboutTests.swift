import XCTest

/// U11: вкладка «О программе».
final class AboutTests: RemOutUITestCase {

    func testAboutShowsVersionAndPrivacyNote() throws {
        launch()
        waitFor(settingsWindow)
        openSection("about", title: "О программе")

        let version = waitFor(element("about.version"))
        XCTAssertEqual(text(of: version), "RemOut 1.0")

        let privacy = waitFor(element("about.privacy"))
        XCTAssertTrue(text(of: privacy).contains("Ничего не пишется на диск"),
                      "Текст: «\(text(of: privacy))»")
    }
}
