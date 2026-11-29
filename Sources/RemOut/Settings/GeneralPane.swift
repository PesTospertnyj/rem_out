import AppKit
import RemOutCore
import SwiftUI

struct GeneralPane: View {
    let engine: LayoutEngine
    let login: LoginItemModel
    let conflict: KeyboardConflictModel
    @Environment(\.l10n) private var l10n

    var body: some View {
        Form {
            Section {
                Picker(l10n("general.default-layout"), selection: Binding(
                    get: { engine.defaultSourceID ?? "" },
                    set: { engine.setDefault($0) }
                )) {
                    ForEach(engine.availableSources) { source in
                        Text(source.name).tag(source.id)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("settings.default-layout")

                Toggle(l10n("general.login"), isOn: Binding(
                    get: { login.isEnabled },
                    set: { login.setEnabled($0) }
                ))
                .toggleStyle(.switch)
                .accessibilityIdentifier("settings.login-toggle")

                if login.needsApproval {
                    Text(l10n("general.login-approval"))
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("settings.login-approval-hint")
                }
                if let error = login.lastError {
                    Text(l10n("general.login-error", error))
                        .foregroundStyle(.red)
                        .accessibilityIdentifier("settings.login-error")
                }
            }

            if conflict.isWarningVisible {
                Section { KeyboardWarning() }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .onAppear { conflict.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            conflict.refresh()
        }
    }
}

private struct KeyboardWarning: View {
    @Environment(\.l10n) private var l10n

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title2)
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 6) {
                Text(l10n("general.warning.title"))
                    .font(.headline)
                Text(l10n("general.warning.body"))
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("settings.keyboard-warning")
                Button(l10n("general.warning.open")) {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.glass)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular.tint(.orange.opacity(0.28)), in: .rect(cornerRadius: 16))
    }
}
