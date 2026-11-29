import XCTest

/// Спайк: UI-тест умеет запустить готовый бандл RemOut и управлять им.
final class SmokeTests: XCTestCase {
    /// Корень репозитория: .../UITests/RemOutUITests/SmokeTests.swift → вверх на три уровня.
    private var projectRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    func testAppLaunches() throws {
        let url = projectRoot.appendingPathComponent("build/RemOut.app")
        let app = XCUIApplication(url: url)
        app.launch()
        defer { app.terminate() }

        // Агент без окна и без Dock живёт в фоне.
        let alive = app.wait(for: .runningBackground, timeout: 10) || app.state == .runningForeground
        XCTAssertTrue(alive, "RemOut не запустился, state=\(app.state.rawValue)")
    }
}
