import AppKit
import RemOutCore
import SwiftUI

@MainActor
enum IconRenderer {
    static func appIconCGImage(_ id: AppIconID, pixels: Int) -> CGImage? {
        let renderer = ImageRenderer(content: AppIconCanvasView(id: id, canvas: CGFloat(pixels)))
        renderer.scale = 1
        return renderer.cgImage
    }

    static func appIconImage(_ id: AppIconID) -> NSImage? {
        guard let cg = appIconCGImage(id, pixels: 1024) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: 512, height: 512))
    }

    /// A template image: the system tints it for light and dark menu bars.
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
}
