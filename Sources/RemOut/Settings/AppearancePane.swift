import RemOutCore
import SwiftUI

/// «Внешний вид»: значок в строке меню и иконка приложения из одобренных вариантов.
struct AppearancePane: View {
    let appearance: AppearanceModel

    private let columns = [GridItem(.adaptive(minimum: 92), spacing: 12)]

    var body: some View {
        Form {
            Section("Значок в строке меню") {
                GlassEffectContainer(spacing: 12) {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(MenuIconID.allCases) { id in
                            IconChoice(
                                title: id.rawValue,
                                name: id.displayName,
                                selected: appearance.menuIconID == id,
                                identifier: "appearance.menu.\(id.rawValue)"
                            ) {
                                appearance.selectMenuIcon(id)
                            } content: {
                                MenuGlyphView(id: id, size: 30).foregroundStyle(.primary)
                            }
                        }
                    }
                }
            }

            Section("Иконка приложения") {
                GlassEffectContainer(spacing: 12) {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(AppIconID.allCases) { id in
                            IconChoice(
                                title: id.rawValue,
                                name: id.displayName,
                                selected: appearance.appIconID == id,
                                identifier: "appearance.app.\(id.rawValue)"
                            ) {
                                appearance.selectAppIcon(id)
                            } content: {
                                AppIconView(id: id, size: 56)
                            }
                        }
                    }
                }

                HStack {
                    Button("Вернуть иконку по умолчанию") { appearance.resetAppIcon() }
                        .buttonStyle(.glass)
                        .accessibilityIdentifier("appearance.reset")
                    Spacer()
                }

                if let error = appearance.lastIconError {
                    Text(error)
                        .font(.callout)
                        .foregroundStyle(.orange)
                        .accessibilityIdentifier("appearance.error")
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }
}

/// Выбираемая плитка: стекло, у выбранной акцентная подсветка и рамка.
private struct IconChoice<Content: View>: View {
    let title: String
    let name: String
    let selected: Bool
    let identifier: String
    let action: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                content()
                Text(title)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(selected ? Color.accentColor : .secondary)
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            // У .plain-кнопки прозрачные области метки не нажимаются, а контурный глиф
            // внутри пустой: без этого клик в центр плитки уходил «в никуда».
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .glassEffect(
            selected ? .regular.tint(.accentColor.opacity(0.3)).interactive() : .regular.interactive(),
            in: .rect(cornerRadius: 18)
        )
        .overlay {
            if selected {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.accentColor, lineWidth: 2)
            }
        }
        .accessibilityLabel(name)
        .accessibilityValue(selected ? "selected" : "unselected")
        .accessibilityIdentifier(identifier)
    }
}
