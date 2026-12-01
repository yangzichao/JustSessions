import AppKit
import SwiftUI

struct ProjectFileDiffTextView: NSViewRepresentable {
    let diff: ProjectFileDiff

    @AppStorage(TranscriptReadingTextSize.userDefaultsKey) private var readingFontSize = TranscriptReadingTextSize.defaultSize

    final class Coordinator {
        /// The text system's root object: AppKit leaves keeping it to whoever assembled the text system.
        // periphery:ignore - held to keep the text system alive.
        var textStorage: NSTextStorage?
        var shownDiff: ProjectFileDiff?
        var shownFont: NSFont?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSScrollView {
        let textStorage = NSTextStorage()
        let layoutManager = ProjectFileDiffLayoutManager()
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
        textView.textContainerInset = NSSize(width: 4, height: 8)
        textView.setAccessibilityIdentifier("changes.diff.text")

        let scrollView = NSScrollView()
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.documentView = textView
        apply(to: textView, coordinator: context.coordinator)
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        apply(to: textView, coordinator: context.coordinator)
    }

    private func apply(to textView: NSTextView, coordinator: Coordinator) {
        let font = NSFont.monospacedSystemFont(ofSize: TranscriptReadingTextSize.clamped(readingFontSize) - 3, weight: .regular)
        guard diff != coordinator.shownDiff || font != coordinator.shownFont else { return }
        coordinator.shownDiff = diff
        coordinator.shownFont = font
        textView.textStorage?.setAttributedString(ProjectFileDiffAttributedText.make(diff, font: font))
    }
}
