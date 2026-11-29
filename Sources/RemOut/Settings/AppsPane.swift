import RemOutCore
import SwiftUI

/// «Приложения»: что RemOut помнит за эту сессию. Список живёт только в памяти.
struct AppsPane: View {
    let engine: LayoutEngine
    let resolver: AppDescriptorResolving

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if engine.remembered.isEmpty {
                ContentUnavailableView(
                    "Пока ничего не запомнено",
                    systemImage: "keyboard",
                    description: Text("Раскладки появятся, когда вы смените её в каком-нибудь приложении.")
                )
                .accessibilityIdentifier("apps.empty")
            } else {
                List(rows, id: \.entry.key) { row in
                    AppRow(
                        entry: row.entry,
                        descriptor: row.descriptor,
                        layoutName: layoutName(for: row.entry.sourceID)
                    ) {
                        engine.forget(key: row.entry.key)
                    }
                }
                .scrollContentBackground(.hidden)
                .contentMargins(.horizontal, 18, for: .scrollContent)
            }

            Text("Только в памяти: список сбрасывается при выходе из RemOut.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 26)
                .padding(.bottom, 14)
                .accessibilityIdentifier("apps.memory-note")
        }
    }

    /// Ядро отдаёт записи по ключу (bundle ID), а пользователь видит имена приложений,
    /// поэтому порядок строк считаем по отображаемому имени.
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
            Button("Забыть", action: forget)
                .buttonStyle(.glass)
                .controlSize(.small)
                .accessibilityIdentifier("apps.forget.\(entry.key)")
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apps.row.\(entry.key)")
    }

    @ViewBuilder
    private var icon: some View {
        if let image = descriptor.icon {
            Image(nsImage: image).resizable().frame(width: 30, height: 30)
        } else {
            // Приложение без иконки: цветная плитка с первой буквой.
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

    /// Стабильный оттенок по имени: одно и то же приложение всегда одного цвета.
    private var hue: Double {
        let sum = descriptor.name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return Double(sum % 360) / 360
    }
}
