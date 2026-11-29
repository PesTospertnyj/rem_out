import SwiftUI

extension View {
    /// Размещает вью в координатах макета (HTML-превью): левый верх `(x, y)` и размер `(w, h)`.
    /// Родитель обязан иметь фиксированный размер, иначе `position` не к чему привязаться.
    func at(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> some View {
        frame(width: w, height: h).position(x: x + w / 2, y: y + h / 2)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 8) & 0xff) / 255,
            blue: Double(hex & 0xff) / 255,
            opacity: opacity
        )
    }
}
