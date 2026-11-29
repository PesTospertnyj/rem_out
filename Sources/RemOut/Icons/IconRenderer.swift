import AppKit
import RemOutCore
import SwiftUI

/// Рисует SwiftUI-иконки в растр для системы: Dock, Finder, .icns и строка меню.
@MainActor
enum IconRenderer {
    enum RenderError: Error { case failed(String) }

    /// Иконка приложения заданного размера в пикселях.
    static func appIconCGImage(_ id: AppIconID, pixels: Int) -> CGImage? {
        let renderer = ImageRenderer(content: AppIconCanvasView(id: id, canvas: CGFloat(pixels)))
        renderer.scale = 1
        return renderer.cgImage
    }

    /// Иконка для Dock и Finder: 1024 px, подаётся как 512 pt @2x.
    static func appIconImage(_ id: AppIconID) -> NSImage? {
        guard let cg = appIconCGImage(id, pixels: 1024) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: 512, height: 512))
    }

    /// Значок строки меню: template-картинка 18 pt @2x (система сама красит её под строку меню).
    static func menuImage(_ id: MenuIconID) -> NSImage {
        let renderer = ImageRenderer(
            content: MenuGlyphView(id: id, size: 18).foregroundStyle(.black)
        )
        renderer.scale = 2
        let image: NSImage
        if let cg = renderer.cgImage {
            image = NSImage(cgImage: cg, size: NSSize(width: 18, height: 18))
        } else {
            image = NSImage(size: NSSize(width: 18, height: 18))
        }
        image.isTemplate = true
        return image
    }

    /// Набор PNG для `iconutil -c icns`.
    static func writeIconset(id: AppIconID, to directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let entries: [(name: String, pixels: Int)] = [
            ("icon_16x16", 16), ("icon_16x16@2x", 32),
            ("icon_32x32", 32), ("icon_32x32@2x", 64),
            ("icon_128x128", 128), ("icon_128x128@2x", 256),
            ("icon_256x256", 256), ("icon_256x256@2x", 512),
            ("icon_512x512", 512), ("icon_512x512@2x", 1024),
        ]
        for entry in entries {
            guard let cg = appIconCGImage(id, pixels: entry.pixels) else {
                throw RenderError.failed("не удалось отрисовать \(entry.name)")
            }
            let rep = NSBitmapImageRep(cgImage: cg)
            guard let png = rep.representation(using: .png, properties: [:]) else {
                throw RenderError.failed("не удалось закодировать \(entry.name)")
            }
            try png.write(to: directory.appendingPathComponent(entry.name + ".png"))
        }
    }
}
