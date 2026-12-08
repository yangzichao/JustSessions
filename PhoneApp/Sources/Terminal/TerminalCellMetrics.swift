import CoreText
import UIKit

enum TerminalCellMetrics {
    static func cellSize(for font: UIFont, displayScale: CGFloat) -> CGSize {
        let width = "W".size(withAttributes: [.font: font]).width
        let height = ceil(CTFontGetAscent(font) + CTFontGetDescent(font) + CTFontGetLeading(font))
        return CGSize(
            width: max(1, (width * displayScale).rounded() / displayScale), height: max(1, ceil(height * displayScale) / displayScale))
    }
}
