import AppKit
import RemOutCore
import SwiftUI

struct GeneralPane: View {
    let engine: LayoutEngine
    let login: LoginItemModel
    let updates: UpdatesModel
    let conflict: KeyboardConflictModel
    let language: LanguageModel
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

                Picker(l10n("general.language"), selection: Binding(
                    get: { language.selected },
                    set: { language.select($0) }
                )) {
                    Text(l10n("general.language.system", language.system.endonym))
                        .tag(AppLanguage?.none)
                    ForEach(AppLanguage.allCases, id: \.self) { item in
                        Text(item.endonym).tag(AppLanguage?.some(item))
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("settings.language")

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

            Section {
                HStack {
                    Picker(l10n("general.updates.interval"), selection: Binding(
                        get: { updates.interval },
                        set: { updates.select($0) }
                    )) {
                        ForEach(UpdateInterval.allCases, id: \.self) { interval in
                            Text(l10n(interval.titleKey)).tag(interval)
                        }
                    }
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("settings.update-interval")

                    Button(l10n("general.updates.check")) { updates.checkNow() }
                        .accessibilityIdentifier("settings.check-updates")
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

private extension UpdateInterval {
    var titleKey: String {
        switch self {
        case .daily: "general.updates.daily"
        case .weekly: "general.updates.weekly"
        case .monthly: "general.updates.monthly"
        case .never: "general.updates.never"
        }
    }
}

private extension AppLanguage {
    /// A language's own name, the same in every UI language so that anyone can find theirs.
    var endonym: String {
        switch self {
        case .english: "English"
        case .ukrainian: "Українська"
        case .russian: "Русский"
        }
    }
}
