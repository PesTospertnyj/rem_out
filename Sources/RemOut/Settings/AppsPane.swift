import RemOutCore
import SwiftUI

struct AppsPane: View {
    let engine: LayoutEngine
    let resolver: AppDescriptorResolving
    @Environment(\.l10n) private var l10n

    var body: some View {
        let rows = rows
        return VStack(alignment: .leading, spacing: 12) {
            if rows.isEmpty {
                ContentUnavailableView(
                    l10n("apps.empty.title"),
                    systemImage: "keyboard",
                    description: Text(l10n("apps.empty.description"))
                )
                .accessibilityIdentifier("apps.empty")
            } else {
                // Not a List: its NSTableView cells can keep a stale height when a row is inserted.
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(rows, id: \.entry.key) { row in
                            AppRow(
                                entry: row.entry,
                                descriptor: row.descriptor,
                                layoutName: layoutName(for: row.entry.sourceID)
                            ) {
                                engine.forget(key: row.entry.key)
                            }
                            if row.entry.key != rows.last?.entry.key { Divider() }
                        }
                    }
                    .padding(.horizontal, 26)
                    .padding(.top, 8)
                }
            }

            Text(l10n("apps.memory-note"))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 26)
                .padding(.bottom, 14)
                .accessibilityIdentifier("apps.memory-note")
        }
    }

    /// The engine orders entries by key (bundle ID), but users see app names, so sort by those.
    private var rows: [(entry: RememberedApp, descriptor: AppDescriptor)] {
        engine.remembered
            .map { (entry: $0, descriptor: resolver.descriptor(forKey: $0.key)) }
            .sorted { $0.descriptor.name.localizedStandardCompare($1.descriptor.name) == .orderedAscending }
    }

    private func layoutName(for sourceID: String) -> String {
        engine.availableSources.first { $0.id == sourceID }?.name ?? sourceID
    }
}

private struct AppRow: View {
    @Environment(\.l10n) private var l10n
    let entry: RememberedApp
    let descriptor: AppDescriptor
    let layoutName: String
    let forget: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            icon
            VStack(alignment: .leading, spacing: 1) {
                Text(descriptor.name).font(.body.weight(.semibold))
                Text(layoutName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("apps.layout.\(entry.key)")
            }
            Spacer()
            Button(l10n("apps.forget"), action: forget)
                .buttonStyle(.glass)
                .controlSize(.small)
                .accessibilityIdentifier("apps.forget.\(entry.key)")
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apps.row.\(entry.key)")
    }

    @ViewBuilder
    private var icon: some View {
        if let image = descriptor.icon {
            Image(nsImage: image).resizable().frame(width: 30, height: 30)
        } else {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color(hue: hue, saturation: 0.55, brightness: 0.85))
                .frame(width: 30, height: 30)
                .overlay {
                    Text(String(descriptor.name.prefix(1)))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                }
        }
    }

    private var hue: Double {
        let sum = descriptor.name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return Double(sum % 360) / 360
    }
}
