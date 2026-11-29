import AppKit
import RemOutCore
import SwiftUI

/// Окно настроек. Каркас: содержимое вкладок добавляется по UI-тестам.
struct SettingsView: View {
    let model: AppModel

    var body: some View {
        Text("RemOut")
            .frame(minWidth: 720, minHeight: 460)
            .onAppear { DockPolicy.windowDidOpen() }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)) { note in
                if let window = note.object as? NSWindow, window.title == SettingsWindow.title {
                    DockPolicy.windowDidClose()
                }
            }
    }
}
