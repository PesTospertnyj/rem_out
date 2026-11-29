import XCTest

/// The test bundle seeds Safari, Telegram, Xcode and Notes.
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

        // The expected order is computed from the displayed names in the user's locale
        // (Cyrillic sorts before Latin on a Russian system), not from bundle IDs.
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

    func testRowAddedWhileTheTabIsVisibleIsNotClipped() throws {
        launch(extraArguments: ["--seed-late"])
        waitFor(settingsWindow)
        openSection("apps", title: "Приложения")
        for key in seeded { waitFor(row(key)) }

        // Slack is added three seconds after launch while the window sits in the background,
        // as when the user switches to that app.
        let slack = "com.tinyspeck.slackmacgap"
        XCUIApplication(bundleIdentifier: "com.apple.finder").activate()
        sleep(5)
        app.activate()
        waitFor(row(slack), "Slack row did not appear")
        sleep(1)

        // A clipped row shows up as a smaller distance to its neighbour.
        let tops = (seeded + [slack]).map { row($0).frame.minY }.sorted()
        let pitches = zip(tops, tops.dropFirst()).map { $1 - $0 }
        XCTAssertEqual(Set(pitches.map { ($0 * 10).rounded() }).count, 1, "Rows are unevenly spaced: \(pitches)")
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
