import AppKit

final class LineNumberRulerView: NSRulerView {
    static let leadingPadding: CGFloat = 8
    static let columnGap: CGFloat = 8
    static let trailingPadding: CGFloat = 4

    private weak var textView: NSTextView?
    private var content: (any LineNumberGutterContent)?
    private var numberAttributes: [NSAttributedString.Key: Any] = [:]
    private(set) var columnWidth: CGFloat = 0

    init(textView: NSTextView, scrollView: NSScrollView) {
        self.textView = textView
        super.init(scrollView: scrollView, orientation: .verticalRuler)
        clipsToBounds = true
    }

    required init(coder: NSCoder) { fatalError("LineNumberRulerView is created in code") }

    func show(_ content: some LineNumberGutterContent, font: NSFont, textColor: NSColor) {
        self.content = content
        numberAttributes = [.font: font, .foregroundColor: textColor]
        let digitWidth = ("0" as NSString).size(withAttributes: [.font: font]).width
        columnWidth = (CGFloat(String(content.largestNumber).count) * digitWidth).rounded(.up)
        let columnCount = CGFloat(content.columnCount)
        ruleThickness =
            Self.leadingPadding + columnCount * columnWidth + (columnCount - 1) * Self.columnGap + Self.trailingPadding
        needsDisplay = true
    }

    func rows(in rect: NSRect) -> [LineNumberGutterRow] {
        guard let content, let textView, let layoutManager = textView.layoutManager, let textContainer = textView.textContainer
        else { return [] }
        let containerOrigin = textView.textContainerOrigin
        let rectInTextView = convert(rect, to: textView)
        let fullWidthRowsInContainer = NSRect(
            x: 0, y: rectInTextView.minY - containerOrigin.y, width: textView.bounds.width, height: rectInTextView.height)
        let glyphRange = layoutManager.glyphRange(forBoundingRect: fullWidthRowsInContainer, in: textContainer)
        var rows: [LineNumberGutterRow] = []
        layoutManager.enumerateLineFragments(forGlyphRange: glyphRange) { lineRect, _, _, lineGlyphRange, _ in
            let characterIndex = layoutManager.characterIndexForGlyph(at: lineGlyphRange.location)
            let lineIndex = TextLineStarts.indexOfLine(containing: characterIndex, lineStarts: content.lineStarts)
            let startsTheLine = content.lineStarts[lineIndex] == characterIndex
            let lineRectInTextView = lineRect.offsetBy(dx: containerOrigin.x, dy: containerOrigin.y)
            let lineRectInRuler = self.convert(lineRectInTextView, from: textView)
            rows.append(
                LineNumberGutterRow(
                    lineIndex: lineIndex,
                    frame: NSRect(x: 0, y: lineRectInRuler.minY, width: self.bounds.width, height: lineRectInRuler.height),
                    numbers: startsTheLine ? content.numbers(ofLine: lineIndex) : [],
                    surface: content.surface(ofLine: lineIndex)
                ))
        }
        return rows
    }

    override func draw(_ dirtyRect: NSRect) {
        for row in rows(in: dirtyRect) {
            if let surface = row.surface {
                surface.setFill()
                row.frame.fill()
            }
            for (columnIndex, number) in row.numbers.enumerated() {
                guard let number else { continue }
                let label = NSAttributedString(string: String(number), attributes: numberAttributes)
                let columnTrailingEdge =
                    Self.leadingPadding + CGFloat(columnIndex + 1) * columnWidth + CGFloat(columnIndex) * Self.columnGap
                label.draw(at: NSPoint(x: columnTrailingEdge - label.size().width, y: row.frame.minY))
            }
        }
    }
}
