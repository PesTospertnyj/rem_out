import XCTest

/// U12: не assertion. Снимает окно каждой вкладки в светлой и тёмной теме и кладёт
/// снимки во вложения результата (раннер UI-тестов в песочнице и не пишет в папку проекта).
/// Выгрузка: `make ui-screenshots` (xcresulttool export attachments → build/ui-screenshots/).
final class ScreenshotTests: RemOutUITestCase {

    private let sections: [(id: String, title: String)] = [
        ("general", "Основные"),
        ("appearance", "Внешний вид"),
        ("apps", "Приложения"),
        ("about", "О программе"),
    ]

    func testCaptureScreenshotsForDesignReview() throws {
        for theme in ["light", "dark"] {
            if app != nil { app.terminate() }
            // Свой флаг: аргумент `-AppleInterfaceStyle Dark` AppKit принимает за файл для
            // открытия, и окно по умолчанию не показывается.
            launch(extraArguments: ["--appearance=\(theme)"])
            waitFor(settingsWindow)

            for section in sections {
                openSection(section.id, title: section.title)
                if section.id == "apps" { waitFor(element("apps.row.com.apple.Notes")) }
                sleep(1)  // анимации стекла и подгрузка

                let attachment = XCTAttachment(screenshot: settingsWindow.screenshot())
                attachment.name = "\(theme)-\(section.id)"
                attachment.lifetime = .keepAlways
                add(attachment)
            }
        }
    }
}
