import RemOutCore

extension AppIconID {
    var nameKey: String { "icon.app.\(rawValue.lowercased())" }
}

extension MenuIconID {
    var nameKey: String { "icon.menu.\(rawValue.lowercased())" }
}
