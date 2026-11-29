import XCTest

/// Captures every tab in light and dark as attachments rather than files: the UI-test runner is sandboxed.
/// Export them with `xcrun xcresulttool export attachments`.
final class ScreenshotTests: RemOutUITestCase {

    private let sections: [(id: String, title: String)] = [
        ("general", "General"),
        ("appearance", "Appearance"),
        ("apps", "Apps"),
        ("about", "About"),
    ]

    func testCaptureScreenshotsForDesignReview() throws {
        for theme in ["light", "dark"] {
            if app != nil { app.terminate() }
            // Not `-AppleInterfaceStyle Dark`: AppKit would take "Dark" for a file to open and show no window.
            launch(extraArguments: ["--system-language=en", "--appearance=\(theme)", "--per-document-input=on"])
            waitFor(settingsWindow)

            for section in sections {
                openSection(section.id, title: section.title)
                if section.id == "apps" { waitFor(element("apps.row.com.apple.Notes")) }
                sleep(1)

                let attachment = XCTAttachment(screenshot: settingsWindow.screenshot())
                attachment.name = "\(theme)-\(section.id)"
                attachment.lifetime = .keepAlways
                add(attachment)
            }
        }
    }
}
