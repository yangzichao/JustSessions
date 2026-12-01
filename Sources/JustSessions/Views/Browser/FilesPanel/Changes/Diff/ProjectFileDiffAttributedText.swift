import AppKit

enum ProjectFileDiffAttributedText {
    static func make(_ diff: ProjectFileDiff, font: NSFont) -> NSAttributedString {
        let text = NSMutableAttributedString()
        for line in diff.lines {
            let (lineText, kind, color) = parts(of: line)
            var attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            if let kind { attributes[ProjectFileDiffLineKind.attributeKey] = kind.rawValue }
            text.append(NSAttributedString(string: lineText + "\n", attributes: attributes))
        }
        return text
    }

    private static func parts(of line: ProjectFileDiff.Line) -> (String, ProjectFileDiffLineKind?, NSColor) {
        switch line {
        case .hunk(let text): (text, .hunk, .secondaryLabelColor)
        case .added(let text): ("+" + text, .added, .labelColor)
        case .removed(let text): ("-" + text, .removed, .labelColor)
        case .context(let text): (" " + text, nil, .labelColor)
        case .note(let text): (text, nil, .tertiaryLabelColor)
        }
    }
}
