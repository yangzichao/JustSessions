import AppKit
import SwiftUI
import SyntaxTint

/// `NSTextView` rather than SwiftUI `Text`: it lays out a megabyte of text at once and brings the Find bar.
struct ProjectFileTextPreview: NSViewRepresentable {
    let text: String
    var tokens: [SyntaxToken] = []
    var place: FilesPanelScrollPlace?
    var recordPlace: (FilesPanelScrollPlace) -> Void = { _ in }

    @AppStorage(TranscriptReadingTextSize.userDefaultsKey) private var readingFontSize = TranscriptReadingTextSize.defaultSize
    @Environment(\.appTheme) private var appTheme
    @Environment(\.colorScheme) private var colorScheme

    struct ShownText: Equatable {
        let text: String
        let tokens: [SyntaxToken]
        let font: NSFont
        let colors: SyntaxTokenColors
        let lineNumberColor: NSColor
    }

    final class Coordinator {
        var shownText: ShownText?
        var scrollPlaceKeeper: TextScrollPlaceKeeper?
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
        textView.layoutManager?.allowsNonContiguousLayout = true
        textView.textContainerInset = NSSize(width: TranscriptColumnLayout.gutterWidth - 5, height: 16)
        textView.setAccessibilityIdentifier("filePreview.text")
        scrollView.verticalRulerView = LineNumberRulerView(textView: textView, scrollView: scrollView)
        scrollView.hasVerticalRuler = true
        scrollView.rulersVisible = true
        context.coordinator.scrollPlaceKeeper = TextScrollPlaceKeeper(scrollView: scrollView, place: place, recordPlace: recordPlace)
        apply(to: scrollView, coordinator: context.coordinator)
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        apply(to: scrollView, coordinator: context.coordinator)
    }

    static func dismantleNSView(_ scrollView: NSScrollView, coordinator: Coordinator) {
        coordinator.scrollPlaceKeeper?.stop()
    }

    private func apply(to scrollView: NSScrollView, coordinator: Coordinator) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        let isDark = colorScheme == .dark
        let shownText = ShownText(
            text: text,
            tokens: tokens,
            font: NSFont.monospacedSystemFont(ofSize: TranscriptReadingTextSize.clamped(readingFontSize) - 2, weight: .regular),
            colors: SyntaxTokenColors(theme: appTheme, isDark: isDark),
            lineNumberColor: NSColor(hexValue: appTheme.colors(isDark: isDark).lineNumberText)
        )
        guard shownText != coordinator.shownText else { return }
        coordinator.shownText = shownText
        coordinator.scrollPlaceKeeper?.keepingPlace {
            textView.textStorage?.setAttributedString(
                ProjectFileCodeAttributedText.make(text, tokens: tokens, font: shownText.font, colors: shownText.colors))
        }
        (scrollView.verticalRulerView as? LineNumberRulerView)?.show(
            CodeLineNumbers(text: text), font: shownText.font, textColor: shownText.lineNumberColor)
    }
}
