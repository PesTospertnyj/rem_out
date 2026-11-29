/// Одобренные варианты иконки приложения (см. design/remout-design.html).
public enum AppIconID: String, CaseIterable, Sendable, Identifiable {
    case a2 = "A2"    // Стопка стёкол
    case a3 = "A3"    // Клавиша и окна
    case a7 = "A7"    // Окна с буквами
    case a8 = "A8"    // Глобус-клавиша
    case a10 = "A10"  // Монограмма R

    /// Иконка, вшитая в бандл при сборке (`AppIcon.icns`). Подпись бандла при ней чистая.
    public static let bundledDefault: AppIconID = .a2

    public var id: String { rawValue }
}

/// Одобренные варианты значка в строке меню.
public enum MenuIconID: String, CaseIterable, Sendable, Identifiable {
    case m1 = "M1"  // Контурная клавиатура
    case m2 = "M2"  // Кейкап с точкой
    case m4 = "M4"  // Глобус в клавише

    public static let `default`: MenuIconID = .m1

    public var id: String { rawValue }
}
