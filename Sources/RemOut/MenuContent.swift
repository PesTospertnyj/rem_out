import AppKit
import RemOutCore
import SwiftUI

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
