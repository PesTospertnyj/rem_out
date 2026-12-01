import RemOutCore
import SwiftUI

struct AppearancePane: View {
    let appearance: AppearanceModel
    @Environment(\.l10n) private var l10n

    private let columns = [GridItem(.adaptive(minimum: 92), spacing: 12)]

    var body: some View {
        Form {
            Section(l10n("appearance.menu-icon")) {
                GlassEffectContainer(spacing: 12) {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(MenuIconID.allCases) { id in
                            IconChoice(
                                title: id.rawValue,
                                name: l10n(id.nameKey),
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

            Section(l10n("appearance.app-icon")) {
                GlassEffectContainer(spacing: 12) {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(AppIconID.allCases) { id in
                            IconChoice(
                                title: id == .auto ? l10n("appearance.auto") : id.rawValue,
                                name: l10n(id.nameKey),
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
                    Button(l10n("appearance.reset")) { appearance.resetAppIcon() }
                        .buttonStyle(.glass)
                        .accessibilityIdentifier("appearance.reset")
                    Spacer()
                }

                if appearance.finderIconFailed {
                    Text(l10n("appearance.finder-error"))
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
            // .plain buttons don't hit-test transparent label areas and outline glyphs are empty
            // inside, so without this a click in the tile center does nothing.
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
