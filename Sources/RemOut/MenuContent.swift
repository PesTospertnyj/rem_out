import AppKit
import RemOutCore
import SwiftUI

struct MenuContent: View {
    let engine: LayoutEngine
    let login: LoginItemModel

    var body: some View {
        Text("Текущая: \(engine.currentSource?.name ?? "—")")

        Picker("Раскладка по умолчанию", selection: Binding(
            get: { engine.defaultSourceID ?? "" },
            set: { engine.setDefault($0) }
        )) {
            ForEach(engine.availableSources) { source in
                Text(source.name).tag(source.id)
            }
        }

        Toggle("Запускать при входе", isOn: Binding(
            get: { login.isEnabled },
            set: { login.setEnabled($0) }
        ))
        if login.needsApproval {
            Text("Нужно разрешение в «Объектах входа»")
        }
        if let error = login.lastError {
            Text("Ошибка: \(error)")
        }

        Divider()

        // Системная опция конфликтует с приложением: подсказка короткими строками.
        Text("Выключите в настройках клавиатуры:")
        Text("«Автоматически переключаться на")
        Text("источник ввода документа»")
        Button("Открыть настройки клавиатуры…") {
            if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
                NSWorkspace.shared.open(url)
            }
        }

        Divider()

        Button("Выход") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
            .onAppear { login.refresh() }
    }
}
