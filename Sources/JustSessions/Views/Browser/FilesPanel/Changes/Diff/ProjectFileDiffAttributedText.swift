import AppKit

enum ProjectFileDiffAttributedText {
    static func make(_ diff: ProjectFileDiff, font: NSFont, colors: ProjectFileDiffColors) -> NSAttributedString {
        let text = NSMutableAttributedString()
        text.beginEditing()
        for (lineIndex, line) in diff.lines.enumerated() {
            let shownLine = ProjectFileDiffShownLine(line, colors: colors)
            var attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: shownLine.textColor]
            if let background = shownLine.background { attributes[ProjectFileDiffLineBackground.attributeKey] = background }
            let lineTextStart = text.length + shownLine.prefix.utf16.count
            text.append(NSAttributedString(string: shownLine.prefix + shownLine.text + "\n", attributes: attributes))
            for token in diff.textTokens(ofLine: lineIndex) {
                let tokenRange = NSRange(location: lineTextStart + token.range.location, length: token.range.length)
                text.addAttribute(.foregroundColor, value: colors.syntax.color(for: token.kind), range: tokenRange)
            }
        }
        text.endEditing()
        return text
    }
}
