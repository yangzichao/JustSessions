import AppKit
import SwiftUI

struct ProjectFileDiffTextView: NSViewRepresentable {
    let diff: ProjectFileDiff
    var place: FilesPanelScrollPlace?
    var recordPlace: (FilesPanelScrollPlace) -> Void = { _ in }

    @AppStorage(TranscriptReadingTextSize.userDefaultsKey) private var readingFontSize = TranscriptReadingTextSize.defaultSize
    @Environment(\.appTheme) private var appTheme
    @Environment(\.colorScheme) private var colorScheme

    struct ShownDiff: Equatable {
        let diff: ProjectFileDiff
        let font: NSFont
        let colors: ProjectFileDiffColors
    }

    final class Coordinator {
        /// The text system's root object: AppKit leaves keeping it to whoever assembled the text system.
        // periphery:ignore - held to keep the text system alive.
        var textStorage: NSTextStorage?
        var shownDiff: ShownDiff?
        var scrollPlaceKeeper: TextScrollPlaceKeeper?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSScrollView {
        let textStorage = NSTextStorage()
        let layoutManager = ProjectFileDiffLayoutManager()
        layoutManager.allowsNonContiguousLayout = true
        textStorage.addLayoutManager(layoutManager)
        let textContainer = NSTextContainer(size: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        textContainer.widthTracksTextView = true
        layoutManager.addTextContainer(textContainer)
        context.coordinator.textStorage = textStorage

        let textView = NSTextView(frame: .zero, textContainer: textContainer)
        textView.isEditable = false
        textView.isSelectable = true
        textView.isRichText = false
        textView.drawsBackground = false
        textView.usesFindBar = true
        textView.isIncrementalSearchingEnabled = true
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.minSize = .zero
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainerInset = NSSize(width: 0, height: 8)
        textView.setAccessibilityIdentifier("changes.diff.text")

        let scrollView = NSScrollView()
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.documentView = textView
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
        let shownDiff = ShownDiff(
            diff: diff,
            font: NSFont.monospacedSystemFont(ofSize: TranscriptReadingTextSize.clamped(readingFontSize) - 3, weight: .regular),
            colors: ProjectFileDiffColors(theme: appTheme, isDark: colorScheme == .dark)
        )
        guard shownDiff != coordinator.shownDiff else { return }
        coordinator.shownDiff = shownDiff
        let shownText = ProjectFileDiffAttributedText.make(diff, font: shownDiff.font, colors: shownDiff.colors)
        coordinator.scrollPlaceKeeper?.keepingPlace { textView.textStorage?.setAttributedString(shownText) }
        (scrollView.verticalRulerView as? LineNumberRulerView)?.show(
            ProjectFileDiffLineNumberGutter(diff: diff, shownText: shownText, colors: shownDiff.colors),
            font: shownDiff.font, textColor: shownDiff.colors.lineNumberText)
    }
}
