import AppKit
import JustSessionsAppearance

extension ProviderIconDrawing {
    func templateImage(size: CGFloat) -> NSImage {
        let path = evenOddPath
        let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { bounds in
            guard let drawingContext = NSGraphicsContext.current?.cgContext else { return false }
            drawingContext.saveGState()
            defer { drawingContext.restoreGState() }
            drawingContext.translateBy(x: bounds.minX, y: bounds.minY)
            drawingContext.scaleBy(x: bounds.width / Self.canvasSide, y: bounds.height / Self.canvasSide)
            drawingContext.addPath(path)
            drawingContext.setFillColor(NSColor.black.cgColor)
            drawingContext.fillPath(using: .evenOdd)
            return true
        }
        image.isTemplate = true
        return image
    }
}
