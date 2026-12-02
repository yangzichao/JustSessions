import AppKit
import SyntaxTint

enum ProjectFileCodeAttributedText {
    static func make(_ text: String, tokens: [SyntaxToken], font: NSFont, colors: ProjectFileSyntaxColors) -> NSAttributedString {
        let attributedText = NSMutableAttributedString(string: text, attributes: [.font: font, .foregroundColor: NSColor.labelColor])
        attributedText.beginEditing()
        for token in tokens {
            attributedText.addAttribute(.foregroundColor, value: colors.color(for: token.kind), range: token.range)
        }
        attributedText.endEditing()
        return attributedText
    }
}
