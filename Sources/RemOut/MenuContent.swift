import AppKit
import RemOutCore
import SwiftUI

/// Короткое меню в строке меню: всё остальное живёт в окне настроек.
struct MenuContent: View {
    let engine: LayoutEngine
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text("Текущая: \(engine.currentSource?.name ?? "—")")

        Divider()

        Button("Настройки…") {
            openWindow(id: SettingsWindow.id)
            DockPolicy.windowDidOpen()
        }
        .keyboardShortcut(",")

        Divider()

        Button("Выход") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }
}
