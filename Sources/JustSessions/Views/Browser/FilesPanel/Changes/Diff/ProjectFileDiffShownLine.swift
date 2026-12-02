import AppKit

struct ProjectFileDiffShownLine {
    let prefix: String
    let text: String
    let background: NSColor?
    let textColor: NSColor

    init(_ line: ProjectFileDiff.Line, colors: ProjectFileDiffColors) {
        switch line {
        case .hunk(let text): (prefix, self.text, background, textColor) = ("", text, colors.hunkLineSurface, colors.hunkText)
        case .added(let text): (prefix, self.text, background, textColor) = ("+", text, colors.addedLineSurface, .labelColor)
        case .removed(let text): (prefix, self.text, background, textColor) = ("-", text, colors.removedLineSurface, .labelColor)
        case .context(let text): (prefix, self.text, background, textColor) = (" ", text, nil, .labelColor)
        case .note(let text): (prefix, self.text, background, textColor) = ("", text, nil, colors.noteText)
        }
    }
}
