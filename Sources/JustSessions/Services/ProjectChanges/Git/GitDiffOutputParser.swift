import Foundation

enum GitDiffOutputParser {
    static func diff(inOutput output: String) -> ProjectFileDiff? {
        guard let startRange = output.range(of: ProjectChangesGitScripts.outputStartMarker + "\n") else { return nil }
        let diffText = String(output[startRange.upperBound...])
        let isTruncated = diffText.utf8.count > ProjectFileDiff.byteLimit
        // Foundation splits a CRLF line at its LF; Swift's `split` would keep CRLF together as one character.
        var textLines = diffText.components(separatedBy: "\n")
        textLines.removeLast()
        var lines: [ProjectFileDiff.Line] = []
        var isBinary = false
        var isInHunk = false
        for textLine in textLines {
            if textLine.hasPrefix("@@") {
                isInHunk = true
                lines.append(.hunk(textLine))
            } else if !isInHunk {
                if textLine.hasPrefix("Binary files ") || textLine == "GIT binary patch" { isBinary = true }
            } else if textLine.hasPrefix("diff --git ") {
                isInHunk = false
            } else if let line = line(fromHunkLine: textLine) {
                lines.append(line)
            }
        }
        return ProjectFileDiff(lines: lines, isBinary: isBinary, isTruncated: isTruncated)
    }

    private static func line(fromHunkLine textLine: String) -> ProjectFileDiff.Line? {
        var text = String(textLine.dropFirst())
        if text.hasSuffix("\r") { text.removeLast() }
        switch textLine.first {
        case "+": return .added(text)
        case "-": return .removed(text)
        case " ": return .context(text)
        case "\\": return .note(textLine)
        default: return nil
        }
    }
}
