import RemOutCore
import SwiftUI

/// Значок строки меню: одноцветный глиф в координатах 24×24, цвет берётся из foregroundStyle.
/// Геометрия повторяет утверждённые SVG (M1, M2, M4) из design/remout-design.html.
struct MenuGlyphView: View {
    let id: MenuIconID
    var size: CGFloat = 24

    var body: some View {
        glyph
            .frame(width: 24, height: 24, alignment: .topLeading)
            .scaleEffect(size / 24)
            .frame(width: size, height: size)
    }

    private var line: StrokeStyle { StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round) }

    @ViewBuilder
    private var glyph: some View {
        ZStack(alignment: .topLeading) {
            switch id {
            case .m1:
                // Контурная клавиатура: ряд клавиш и пробел.
                RoundedRectangle(cornerRadius: 2.6, style: .continuous)
                    .stroke(.foreground, style: line).at(2.5, 6.5, 19, 11)
                ForEach([6.8, 10.3, 13.7, 17.2], id: \.self) { x in
                    Circle().fill(.foreground).at(x - 0.95, 10.3 - 0.95, 1.9, 1.9)
                }
                Path { p in
                    p.move(to: CGPoint(x: 7.5, y: 14)); p.addLine(to: CGPoint(x: 16.5, y: 14))
                }
                .stroke(.foreground, style: line)
            case .m2:
                // Кейкап с точкой.
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .stroke(.foreground, style: line).at(4, 4, 16, 16)
                Circle().fill(.foreground).at(12 - 2.7, 12 - 2.7, 5.4, 5.4)
            case .m4:
                // Глобус в клавише.
                RoundedRectangle(cornerRadius: 5.2, style: .continuous)
                    .stroke(.foreground, style: line).at(3, 3, 18, 18)
                Circle().stroke(.foreground, style: line).at(7, 7, 10, 10)
                Ellipse().stroke(.foreground, style: line).at(12 - 2.2, 7, 4.4, 10)
                Path { p in
                    p.move(to: CGPoint(x: 7, y: 12)); p.addLine(to: CGPoint(x: 17, y: 12))
                }
                .stroke(.foreground, style: line)
            }
        }
    }
}
