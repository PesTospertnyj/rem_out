import RemOutCore

/// Названия вариантов из дизайн-ревью (используются в окне настроек и как accessibility-метки).
extension AppIconID {
    var displayName: String {
        switch self {
        case .a2: "Стопка стёкол"
        case .a3: "Клавиша и окна"
        case .a7: "Окна с буквами"
        case .a8: "Глобус-клавиша"
        case .a10: "Монограмма R"
        }
    }
}

extension MenuIconID {
    var displayName: String {
        switch self {
        case .m1: "Контурная клавиатура"
        case .m2: "Кейкап с точкой"
        case .m4: "Глобус в клавише"
        }
    }
}
