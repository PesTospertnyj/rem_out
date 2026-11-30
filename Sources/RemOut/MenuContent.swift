import AppKit
import RemOutCore
import SwiftUI

struct MenuContent: View {
    let engine: LayoutEngine
    let updates: UpdatesModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.l10n) private var l10n

    var body: some View {
        Text(l10n("menu.current", engine.currentSource?.name ?? "—"))

        Divider()

        if let version = updates.availableVersion {
            Button(l10n("menu.update-available", version)) { updates.checkNow() }
        }

        Button(l10n("menu.settings")) {
            openWindow(id: SettingsWindow.id)
            DockPolicy.windowDidOpen()
        }
        .keyboardShortcut(",")

        Divider()

        Button(l10n("menu.quit")) { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }
}
