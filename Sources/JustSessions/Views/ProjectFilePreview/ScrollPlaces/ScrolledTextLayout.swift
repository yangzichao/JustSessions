import AppKit

@MainActor
struct ScrolledTextLayout {
    struct Place: Equatable {
        let characterIndex: Int
        let offset: CGFloat
    }

    private static let characterCountPerStep = 16_000

    private let clipView: NSClipView
    private let scrollView: NSScrollView
    private let textView: NSTextView
    private let layoutManager: NSLayoutManager
    private let textContainer: NSTextContainer

    init?(_ scrollView: NSScrollView?) {
        guard let scrollView, let textView = scrollView.documentView as? NSTextView, let layoutManager = textView.layoutManager,
            let textContainer = textView.textContainer
        else { return nil }
        self.scrollView = scrollView
        self.textView = textView
        self.layoutManager = layoutManager
        self.textContainer = textContainer
        clipView = scrollView.contentView
    }

    func layOutOnlyWhatIsNeeded() {
        layoutManager.allowsNonContiguousLayout = true
        textContainer.widthTracksTextView = false
    }

    var viewportTop: CGFloat { clipView.bounds.minY }

    var showsText: Bool { clipView.bounds.width > 0 && clipView.bounds.height > 0 && textView.textLength > 0 }

    var isTextAsWideAsItsView: Bool { abs(widthForText - textContainer.size.width) <= 0.5 }

    func fitTextToItsView() {
        textContainer.size = NSSize(width: widthForText, height: textContainer.size.height)
    }

    var placeAtViewportTop: Place? {
        guard showsText else { return nil }
        layOutText(from: topInContainer)
        let top = topInContainer
        let glyphIndex = layoutManager.glyphIndex(for: NSPoint(x: 0, y: max(0, top)), in: textContainer)
        var lineGlyphs = NSRange()
        let lineRect = layoutManager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: &lineGlyphs)
        return Place(characterIndex: layoutManager.characterIndexForGlyph(at: lineGlyphs.location), offset: top - lineRect.minY)
    }

    func scroll(to place: Place?) {
        guard showsText else { return }
        layOutLineOfInsertionPoint()
        layOutText(from: top(of: place))
        let top = top(of: place)
        let heightThroughPlace = top + clipView.bounds.height + 2 * textView.textContainerInset.height
        if textView.frame.height < heightThroughPlace {
            textView.setFrameSize(NSSize(width: textView.frame.width, height: heightThroughPlace))
        }
        var proposedBounds = clipView.bounds
        proposedBounds.origin.y = top + textView.textContainerOrigin.y
        let origin = clipView.constrainBoundsRect(proposedBounds).origin
        guard origin != clipView.bounds.origin else { return }
        clipView.scroll(to: origin)
        scrollView.reflectScrolledClipView(clipView)
    }

    func layOutMoreText() -> Bool {
        let firstUnlaid = layoutManager.firstUnlaidCharacterIndex()
        guard firstUnlaid < textView.textLength else { return false }
        layoutManager.ensureLayout(
            forCharacterRange: NSRange(
                location: firstUnlaid, length: min(Self.characterCountPerStep, textView.textLength - firstUnlaid)))
        return layoutManager.firstUnlaidCharacterIndex() > firstUnlaid
    }

    private var widthForText: CGFloat { max(0, textView.frame.width - 2 * textView.textContainerInset.width) }

    private var topInContainer: CGFloat { clipView.bounds.minY - textView.textContainerOrigin.y }

    private func top(of place: Place?) -> CGFloat {
        guard let place else { return -textView.textContainerOrigin.y }
        let glyphIndex = layoutManager.glyphIndexForCharacter(at: min(place.characterIndex, textView.textLength - 1))
        return layoutManager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: nil).minY + place.offset
    }

    private func layOutText(from top: CGFloat) {
        let viewport = NSRect(x: 0, y: top, width: textContainer.size.width, height: clipView.bounds.height)
        layoutManager.ensureLayout(forBoundingRect: viewport, in: textContainer)
    }

    private func layOutLineOfInsertionPoint() {
        let insertionPoint = min(textView.selectedRange().location, textView.textLength - 1)
        layoutManager.ensureLayout(forCharacterRange: NSRange(location: insertionPoint, length: 1))
    }
}
