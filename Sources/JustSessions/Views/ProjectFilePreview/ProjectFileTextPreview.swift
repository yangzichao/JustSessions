import AppKit
import SwiftUI
import SyntaxTint

/// `NSTextView` rather than SwiftUI `Text`: it lays out a megabyte of text at once and brings the Find bar.
struct ProjectFileTextPreview: NSViewRepresentable {
    let text: String
    var tokens: [SyntaxToken] = []

    @AppStorage(TranscriptReadingTextSize.userDefaultsKey) private var readingFontSize = TranscriptReadingTextSize.defaultSize
    @Environment(\.appTheme) private var appTheme
    @Environment(\.colorScheme) private var colorScheme

    struct ShownText: Equatable {
        let text: String
        let tokens: [SyntaxToken]
        let font: NSFont
        let colors: ProjectFileSyntaxColors
    }

    final class Coordinator {
        var shownText: ShownText?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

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
        apply(to: textView, coordinator: context.coordinator)
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        apply(to: textView, coordinator: context.coordinator)
    }

    private func apply(to textView: NSTextView, coordinator: Coordinator) {
        let shownText = ShownText(
            text: text,
            tokens: tokens,
            font: NSFont.monospacedSystemFont(ofSize: TranscriptReadingTextSize.clamped(readingFontSize) - 2, weight: .regular),
            colors: ProjectFileSyntaxColors(theme: appTheme, isDark: colorScheme == .dark)
        )
        guard shownText != coordinator.shownText else { return }
        let textChanged = shownText.text != coordinator.shownText?.text
        coordinator.shownText = shownText
        textView.textStorage?.setAttributedString(
            ProjectFileCodeAttributedText.make(text, tokens: tokens, font: shownText.font, colors: shownText.colors))
        if textChanged { textView.scrollToBeginningOfDocument(nil) }
    }
}
