import AppKit
import RemOutCore
import SwiftUI

enum SettingsWindow {
    static let id = "settings"
    static let title = "RemOut"
}

struct RemOutApp: App {
    private let model = AppModel.shared

    var body: some Scene {
        MenuBarExtra {
            MenuContent(engine: model.engine)
        } label: {
            Image(nsImage: IconRenderer.menuImage(model.appearance.menuIconID))
                .accessibilityLabel("RemOut")
        }
        .menuBarExtraStyle(.menu)

        Window(SettingsWindow.title, id: SettingsWindow.id) {
            SettingsView(model: model)
        }
        // Окно открывается из меню; при запуске только по флагу --open-settings (UI-тесты).
        .defaultLaunchBehavior(model.options.openSettings ? .presented : .suppressed)
        .restorationBehavior(.disabled)
    }
}
