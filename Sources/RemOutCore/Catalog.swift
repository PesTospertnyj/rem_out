/// Variants approved in design/remout-design.html.
public enum AppIconID: String, CaseIterable, Sendable, Identifiable {
    case a2 = "A2"
    case a3 = "A3"
    case a7 = "A7"
    case a8 = "A8"
    case a10 = "A10"

    /// Baked into the bundle as `AppIcon.icns`; with it the bundle stays pristine and its signature valid.
    public static let bundledDefault: AppIconID = .a2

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
