import RemOutCore

extension AppIconID {
    var nameKey: String { "icon.app.\(rawValue.lowercased())" }

    func title(_ l10n: Localizer) -> String { self == .auto ? l10n("appearance.auto") : rawValue }
}

extension MenuIconID {
    var nameKey: String { "icon.menu.\(rawValue.lowercased())" }
}
