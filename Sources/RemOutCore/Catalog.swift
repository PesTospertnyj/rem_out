/// Variants approved in design/remout-design.html.
public enum AppIconID: String, CaseIterable, Sendable, Identifiable {
    /// Light and dark artwork in the bundle; the system picks one by the current theme.
    case auto = "Auto"
    case a2 = "A2"
    case a3 = "A3"
    case a7 = "A7"
    case a8 = "A8"

    /// Compiled into the bundle as `AppIcon.icon`; with it the bundle stays pristine and its signature valid.
    public static let bundledDefault: AppIconID = .auto

    public var id: String { rawValue }
}

/// Variants approved in design/remout-design.html.
public enum MenuIconID: String, CaseIterable, Sendable, Identifiable {
    case m1 = "M1"
    case m2 = "M2"
    case m4 = "M4"

    public static let `default`: MenuIconID = .m1

    public var id: String { rawValue }
}
