import SwiftUI

struct AssistantMessageView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(AssistantMessageSegment.parse(text).enumerated()), id: \.offset) { _, segment in
                switch segment {
                case .paragraph(let paragraph):
                    Text(Self.inlineMarkdown(paragraph))
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                case .heading(let heading):
                    Text(Self.inlineMarkdown(heading))
                        .font(.headline)
                case .codeBlock(let code):
                    CodeBlockView(code: code)
                }
            }
        }
        .foregroundStyle(ThemePalette.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
    }

    private static func inlineMarkdown(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}

struct CodeBlockView: View {
    let code: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Text(code)
                .font(.system(.footnote, design: .monospaced))
                .padding(12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ThemePalette.raisedSurface, in: RoundedRectangle(.panel))
        .overlay(RoundedRectangle(.panel).stroke(ThemePalette.hairline, lineWidth: 1))
    }
}
