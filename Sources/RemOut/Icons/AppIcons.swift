import RemOutCore
import SwiftUI

/// Иконка приложения, нарисованная в координатах макета 120×120 (сквиркл 108×108 с полем 6).
/// Геометрия повторяет утверждённые SVG из design/remout-design.html.
struct AppIconView: View {
    let id: AppIconID
    var size: CGFloat = 120

    var body: some View {
        IconArtwork(id: id)
            .frame(width: 120, height: 120)
            .scaleEffect(size / 120)
            .frame(width: size, height: size)
    }
}

/// Иконка в канве для системы (Dock, Finder, .icns): сквиркл занимает ~80,5% канвы,
/// как в шаблоне macOS, плюс мягкая тень.
struct AppIconCanvasView: View {
    let id: AppIconID
    let canvas: CGFloat

    var body: some View {
        // Сквиркл в AppIconView занимает 90% кадра; нужно 80,5% канвы.
        AppIconView(id: id, size: canvas * 0.805 / 0.9)
            .shadow(color: .black.opacity(0.28), radius: canvas * 0.012, x: 0, y: canvas * 0.01)
            .frame(width: canvas, height: canvas)
    }
}

// MARK: - Палитры

private extension AppIconID {
    /// Верх и низ градиентной основы, как в макете.
    var palette: (top: Color, bottom: Color) {
        switch self {
        case .a2: (Color(hex: 0x3fd0c9), Color(hex: 0x2b6be0))
        case .a3: (Color(hex: 0x9b6bff), Color(hex: 0xe0508f))
        case .a7: (Color(hex: 0x5b6cff), Color(hex: 0xa855f7))
        case .a8: (Color(hex: 0x7dd3fc), Color(hex: 0x2563eb))
        case .a10: (Color(hex: 0x4b5563), Color(hex: 0x111827))
        }
    }
}

// MARK: - Основа: градиент, блик, обводка

private struct IconArtwork: View {
    let id: AppIconID

    var body: some View {
        let colors = id.palette
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 27, style: .continuous)
                .fill(LinearGradient(colors: [colors.top, colors.bottom], startPoint: .top, endPoint: .bottom))
                .at(6, 6, 108, 108)

            UnevenRoundedRectangle(topLeadingRadius: 27, bottomLeadingRadius: 0,
                                   bottomTrailingRadius: 0, topTrailingRadius: 27, style: .continuous)
                .fill(LinearGradient(stops: [
                    .init(color: .white.opacity(0.6), location: 0),
                    .init(color: .white.opacity(0.08), location: 0.6),
                    .init(color: .white.opacity(0), location: 1),
                ], startPoint: .top, endPoint: .bottom))
                .at(6, 6, 108, 54)

            ZStack(alignment: .topLeading) { content(colors) }
                .frame(width: 120, height: 120, alignment: .topLeading)
                .mask {
                    RoundedRectangle(cornerRadius: 27, style: .continuous)
                        .frame(width: 108, height: 108)
                        .frame(width: 120, height: 120)
                }

            RoundedRectangle(cornerRadius: 26.5, style: .continuous)
                .strokeBorder(LinearGradient(stops: [
                    .init(color: .white.opacity(0.8), location: 0),
                    .init(color: .white.opacity(0.08), location: 0.5),
                    .init(color: .black.opacity(0.28), location: 1),
                ], startPoint: .top, endPoint: .bottom), lineWidth: 1)
                .at(6.5, 6.5, 107, 107)
        }
        .frame(width: 120, height: 120, alignment: .topLeading)
    }

    @ViewBuilder
    private func content(_ c: (top: Color, bottom: Color)) -> some View {
        switch id {
        case .a2: StackedGlass(ink: c.bottom)
        case .a3: KeyAndWindows(ink: c.bottom)
        case .a7: LettersInWindows(ink: c.top)
        case .a8: GlobeKey(ink: c.bottom)
        case .a10: MonogramR()
        }
    }
}

// MARK: - Общие детали

private let iconFont = Font.Design.rounded

private func letter(_ text: String, _ size: CGFloat, _ color: Color, design: Font.Design = .rounded) -> some View {
    Text(text)
        .font(.system(size: size, weight: .bold, design: design))
        .foregroundStyle(color)
}

private struct KeyCap: View {
    var radius: CGFloat
    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(LinearGradient(colors: [.white, Color(hex: 0xe6ebf7)], startPoint: .top, endPoint: .bottom))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(.white.opacity(0.9), lineWidth: 1))
            .shadow(color: Color(hex: 0x0b1b4d).opacity(0.3), radius: 5, x: 0, y: 2.5)
    }
}

private struct GlassPane: View {
    var radius: CGFloat
    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(LinearGradient(colors: [.white.opacity(0.62), .white.opacity(0.22)], startPoint: .top, endPoint: .bottom))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(.white.opacity(0.9), lineWidth: 1))
            .shadow(color: Color(hex: 0x0b1b4d).opacity(0.3), radius: 5, x: 0, y: 2.5)
    }
}

private struct MiniWindow: View {
    var opacity: Double
    var ink: Color
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.white.opacity(opacity))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(.white.opacity(0.9), lineWidth: 1))
                .shadow(color: Color(hex: 0x0b1b4d).opacity(0.3), radius: 5, x: 0, y: 2.5)
            ForEach([9.0, 16.0, 23.0], id: \.self) { dx in
                Circle().fill(ink.opacity(0.5)).frame(width: 4.4, height: 4.4)
                    .position(x: dx, y: 7.5)
            }
        }
    }
}

// MARK: - A2 Стопка стёкол

private struct StackedGlass: View {
    let ink: Color
    var body: some View {
        Group {
            GlassPane(radius: 12).at(20, 18, 80, 34)
            letter("あ", 15, .white).position(x: 38, y: 29)
            Capsule().fill(.white.opacity(0.6)).at(52, 26, 38, 6)

            GlassPane(radius: 12).at(20, 40, 80, 34)
            letter("Я", 15, .white).position(x: 38, y: 51)
            Capsule().fill(.white.opacity(0.6)).at(52, 48, 38, 6)

            KeyCap(radius: 12).at(20, 62, 80, 34)
            letter("A", 18, ink).position(x: 38, y: 79)
            Capsule().fill(ink.opacity(0.35)).at(52, 76, 38, 6)
        }
    }
}

// MARK: - A3 Клавиша и окна

private struct KeyAndWindows: View {
    let ink: Color
    var body: some View {
        Group {
            MiniWindow(opacity: 0.45, ink: ink).at(16, 18, 54, 40)
            MiniWindow(opacity: 0.65, ink: ink).at(48, 28, 56, 40)
            KeyCap(radius: 13).at(32, 56, 56, 42)
            letter("A", 28, ink).position(x: 60, y: 78)
        }
    }
}

// MARK: - A7 Окна с буквами

private struct LettersInWindows: View {
    let ink: Color
    var body: some View {
        Group {
            MiniWindow(opacity: 0.55, ink: ink).at(14, 20, 58, 46)
            letter("A", 18, ink).position(x: 26, y: 54)
            MiniWindow(opacity: 0.75, ink: ink).at(36, 38, 58, 46)
            letter("Я", 18, ink).position(x: 48, y: 71)
            MiniWindow(opacity: 0.95, ink: ink).at(56, 56, 52, 46)
            letter("あ", 24, ink).position(x: 82, y: 84)
        }
    }
}

// MARK: - A8 Глобус-клавиша

private struct GlobeKey: View {
    let ink: Color
    var body: some View {
        Group {
            KeyCap(radius: 20).at(22, 22, 76, 76)
            Circle().stroke(ink, lineWidth: 3.5).at(36, 36, 48, 48)
            Ellipse().stroke(ink, lineWidth: 3).at(50, 36, 20, 48)
            Path { p in
                p.move(to: CGPoint(x: 36, y: 60)); p.addLine(to: CGPoint(x: 84, y: 60))
                p.move(to: CGPoint(x: 40, y: 46)); p.addLine(to: CGPoint(x: 80, y: 46))
                p.move(to: CGPoint(x: 40, y: 74)); p.addLine(to: CGPoint(x: 80, y: 74))
            }
            .stroke(ink, style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
            Circle().fill(Color(hex: 0x34d399))
                .overlay(Circle().strokeBorder(.white, lineWidth: 2.6))
                .shadow(color: Color(hex: 0x0b1b4d).opacity(0.3), radius: 5, x: 0, y: 2.5)
                .at(83, 19, 18, 18)
        }
    }
}

// MARK: - A10 Монограмма R

private struct MonogramR: View {
    var body: some View {
        Group {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.white.opacity(0.1))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(.white.opacity(0.4), lineWidth: 1))
                .shadow(color: Color(hex: 0x0b1b4d).opacity(0.3), radius: 5, x: 0, y: 2.5)
                .at(26, 26, 68, 68)
            letter("R", 54, .white, design: .monospaced).position(x: 60, y: 56)
            Capsule().fill(Color(hex: 0x5eead4)).at(42, 80, 36, 5)
        }
    }
}
