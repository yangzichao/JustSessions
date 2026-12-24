import Foundation

/// The text of the blocks `TranscriptMarkdownParser` shows. Foundation parses Markdown the same way for both, but
/// building an `AttributedString` takes most of the time, and threads building them wait for one lock.
enum TranscriptMarkdownText {
    static func segments(of source: String) -> [String] {
        autoreleasepool {
            let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .full)
            guard let text = try? NSAttributedString(markdown: Data(source.utf8), options: options) else { return [source] }
            var segments: [String] = []
            var hasBlocks = false
            text.enumerateAttribute(.presentationIntentAttributeName, in: NSRange(location: 0, length: text.length)) { intent, range, _ in
                guard let block = (intent as? PresentationIntent)?.components.first else { return }
                hasBlocks = true
                if case .thematicBreak = block.kind { return }
                segments.append(keepingLineBreaks(in: text, range))
            }
            return hasBlocks || source.isEmpty ? segments : [source]
        }
    }

    private static func keepingLineBreaks(in text: NSAttributedString, _ range: NSRange) -> String {
        let string = text.string as NSString
        var segment = ""
        text.enumerateAttribute(.inlinePresentationIntent, in: range) { intent, range, _ in
            let intent = InlinePresentationIntent(rawValue: (intent as? NSNumber)?.uintValue ?? 0)
            segment += intent.contains(.softBreak) ? "\n" : string.substring(with: range)
        }
        return segment
    }
}
