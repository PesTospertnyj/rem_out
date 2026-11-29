import XCTest

/// U10: вкладка «Приложения»: запомненные за сессию раскладки.
/// Тестовый бандл засевает Safari, Telegram, Xcode и «Заметки».
final class AppsTests: RemOutUITestCase {

    private let seeded = [
        "com.apple.Safari", "ru.keepcoder.Telegram", "com.apple.dt.Xcode", "com.apple.Notes",
    ]

    private func openApps() {
        launch()
        waitFor(settingsWindow)
        openSection("apps", title: "Приложения")
    }

    private func row(_ key: String) -> XCUIElement { element("apps.row.\(key)") }

    func testAppsListShowsSeededRowsWithNamesAndLayouts() throws {
        openApps()

        for key in seeded { waitFor(row(key), "Нет строки \(key)") }

        XCTAssertTrue(app.staticTexts["Safari"].exists, "Нет имени Safari")
        XCTAssertTrue(app.staticTexts["Telegram"].exists, "Нет имени Telegram")
        XCTAssertTrue(app.staticTexts["Xcode"].exists, "Нет имени Xcode")
        XCTAssertTrue(app.staticTexts["Заметки"].exists, "Нет имени «Заметки»")

        XCTAssertEqual(text(of: element("apps.layout.com.apple.Safari")), "U.S.")
        XCTAssertEqual(text(of: element("apps.layout.ru.keepcoder.Telegram")), "Русская")
    }

    func testRowsAreSortedByDisplayedName() throws {
        openApps()
        for key in seeded { waitFor(row(key)) }

        // Ожидаемый порядок считаем по именам, которые видит пользователь, в его локали
        // (на русской кириллица идёт раньше латиницы). Порядок по ключу (bundle ID)
        // дал бы другой результат: com.apple.Notes, com.apple.Safari, com.apple.dt.Xcode, ru.*.
        let names = [
            "com.apple.Safari": "Safari", "ru.keepcoder.Telegram": "Telegram",
            "com.apple.dt.Xcode": "Xcode", "com.apple.Notes": "Заметки",
        ]
        let expectedOrder = names.keys.sorted {
            names[$0]!.localizedStandardCompare(names[$1]!) == .orderedAscending
        }
        let tops = expectedOrder.map { row($0).frame.minY }

        XCTAssertEqual(tops, tops.sorted(),
                       "Строки идут не в алфавитном порядке имён: \(expectedOrder) → \(tops)")
    }

    func testMemoryOnlyNoteIsShown() throws {
        openApps()
        waitFor(row(seeded[0]))

        let note = waitFor(element("apps.memory-note"), "Нет подписи «только в памяти»")
        XCTAssertTrue(text(of: note).contains("Только в памяти"), "Текст: «\(text(of: note))»")
    }

    func testForgetRemovesOneRowAndEmptyStateAppearsAfterAll() throws {
        openApps()
        for key in seeded { waitFor(row(key)) }

        element("apps.forget.ru.keepcoder.Telegram").click()

        waitUntil("Строка Telegram должна исчезнуть") { !self.row("ru.keepcoder.Telegram").exists }
        for key in seeded where key != "ru.keepcoder.Telegram" {
            XCTAssertTrue(row(key).exists, "Лишняя строка пропала: \(key)")
        }
        XCTAssertFalse(element("apps.empty").exists)

        for key in seeded where key != "ru.keepcoder.Telegram" {
            element("apps.forget.\(key)").click()
            waitUntil("Строка \(key) должна исчезнуть") { !self.row(key).exists }
        }
        waitFor(element("apps.empty"), "Нет пустого состояния после удаления всех строк")
    }
}
