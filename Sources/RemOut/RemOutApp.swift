import AppKit
import RemOutCore
import SwiftUI

enum SettingsWindow {
    static let id = "settings"
    static let title = "RemOut"
}

@main
struct RemOutApp: App {
    private let model = AppModel.shared

    /// Reading `resolved` here subscribes the scene to language changes.
    private var l10n: Localizer { Localizer(language: model.language.resolved) }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(engine: model.engine, updates: model.updates)
                .environment(\.l10n, l10n)
        } label: {
            Image(nsImage: IconRenderer.menuImage(model.appearance.menuIconID))
                .accessibilityLabel("RemOut")
        }
        .menuBarExtraStyle(.menu)

        Window(SettingsWindow.title, id: SettingsWindow.id) {
            SettingsView(model: model)
                .environment(\.l10n, l10n)
        }
        // Opened from the menu; at launch only with --open-settings (UI tests).
        .defaultLaunchBehavior(model.options.openSettings ? .presented : .suppressed)
        .restorationBehavior(.disabled)
    }
}
