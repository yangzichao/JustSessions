import AppKit
import SwiftUI

/// `NSTextView` rather than SwiftUI `Text`: it lays out a megabyte of text at once and brings the Find bar.
struct ProjectFileTextPreview: NSViewRepresentable {
    let text: String

    @AppStorage(TranscriptReadingTextSize.userDefaultsKey) private var readingFontSize = TranscriptReadingTextSize.defaultSize

    private var fontSize: CGFloat {
        TranscriptReadingTextSize.clamped(readingFontSize) - 2
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        scrollView.drawsBackground = false
        scrollView.autohidesScrollers = true
        guard let textView = scrollView.documentView as? NSTextView else { return scrollView }
        textView.isEditable = false
        textView.isSelectable = true
        textView.isRichText = false
        textView.drawsBackground = false
        textView.usesFindBar = true
        textView.isIncrementalSearchingEnabled = true
        textView.textContainerInset = NSSize(width: TranscriptColumnLayout.gutterWidth - 5, height: 16)
        textView.setAccessibilityIdentifier("filePreview.text")
        apply(to: textView)
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        apply(to: textView)
    }

    private func apply(to textView: NSTextView) {
        let font = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        if textView.font != font { textView.font = font }
        if textView.textColor != .labelColor { textView.textColor = .labelColor }
        if textView.string != text {
            textView.string = text
            textView.scrollToBeginningOfDocument(nil)
        }
    }
}
