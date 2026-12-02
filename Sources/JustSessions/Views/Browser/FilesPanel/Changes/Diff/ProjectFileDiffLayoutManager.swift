import AppKit

/// Fills an added, removed, or hunk line's background across the whole text view, wrapped lines included, where a
/// background color attribute would cover only the text.
final class ProjectFileDiffLayoutManager: NSLayoutManager {
    override func drawBackground(forGlyphRange glyphsToShow: NSRange, at origin: NSPoint) {
        if let textStorage, let textView = textContainers.first?.textView {
            // AppKit draws text on the main thread.
            let lineWidth = MainActor.assumeIsolated { textView.bounds.width }
            enumerateLineFragments(forGlyphRange: glyphsToShow) { lineRect, _, _, lineGlyphRange, _ in
                let characterIndex = self.characterIndexForGlyph(at: lineGlyphRange.location)
                guard characterIndex < textStorage.length,
                    let background = textStorage.attribute(
                        ProjectFileDiffLineBackground.attributeKey, at: characterIndex, effectiveRange: nil) as? NSColor
                else { return }
                background.setFill()
                NSRect(x: 0, y: origin.y + lineRect.minY, width: lineWidth, height: lineRect.height).fill()
            }
        }
        // After the line fills, so the selection draws over them.
        super.drawBackground(forGlyphRange: glyphsToShow, at: origin)
    }
}
