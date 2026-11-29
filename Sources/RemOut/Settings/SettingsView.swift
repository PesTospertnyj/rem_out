import AppKit
import RemOutCore
import SwiftUI

enum SettingsSection: String, CaseIterable, Identifiable, Hashable {
    case general, appearance, apps, about

    var id: String { rawValue }

    var titleKey: String { "settings.section.\(rawValue)" }

    var symbol: String {
        switch self {
        case .general: "slider.horizontal.3"
        case .appearance: "circle.lefthalf.filled"
        case .apps: "square.grid.2x2"
        case .about: "info.circle"
        }
    }
}

/// On macOS 26 the NavigationSplitView sidebar gets Liquid Glass from the system.
struct SettingsView: View {
    let model: AppModel
    @Environment(\.l10n) private var l10n
    @State private var section: SettingsSection? = .general

    var body: some View {
        NavigationSplitView {
            List(SettingsSection.allCases, selection: $section) { item in
                Label(l10n(item.titleKey), systemImage: item.symbol)
                    .tag(item)
                    .accessibilityIdentifier("settings.sidebar.\(item.rawValue)")
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 240)
        } detail: {
            detail(for: section ?? .general)
        }
        .frame(minWidth: 760, minHeight: 500)
        .onAppear { DockPolicy.windowDidOpen() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)) { note in
            if let window = note.object as? NSWindow, window.title == SettingsWindow.title {
                DockPolicy.windowDidClose()
            }
        }
    }

    private func detail(for section: SettingsSection) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(l10n(section.titleKey))
                .font(.title.bold())
                .padding(.horizontal, 26)
                .padding(.top, 20)
                .accessibilityIdentifier("settings.title")

            switch section {
            case .general:
                GeneralPane(engine: model.engine, login: model.login, conflict: model.keyboardConflict, language: model.language)
            case .appearance:
                AppearancePane(appearance: model.appearance)
            case .apps:
                AppsPane(engine: model.engine, resolver: model.apps)
            case .about:
                AboutPane(appearance: model.appearance)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
