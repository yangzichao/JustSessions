struct ProjectFileDiffLineNumbers {
    let old: Int?
    let new: Int?

    static let unnumbered = ProjectFileDiffLineNumbers(old: nil, new: nil)
}

extension ProjectFileDiff {
    var lineNumbers: [ProjectFileDiffLineNumbers] {
        var nextOldLine: Int?
        var nextNewLine: Int?
        return lines.map { line in
            switch line {
            case .hunk(let header):
                let hunkStart = ProjectFileDiffHunkStart(header: header)
                nextOldLine = hunkStart?.oldLine
                nextNewLine = hunkStart?.newLine
                return .unnumbered
            case .context:
                defer {
                    nextOldLine = nextOldLine.map { $0 + 1 }
                    nextNewLine = nextNewLine.map { $0 + 1 }
                }
                return ProjectFileDiffLineNumbers(old: nextOldLine, new: nextNewLine)
            case .removed:
                defer { nextOldLine = nextOldLine.map { $0 + 1 } }
                return ProjectFileDiffLineNumbers(old: nextOldLine, new: nil)
            case .added:
                defer { nextNewLine = nextNewLine.map { $0 + 1 } }
                return ProjectFileDiffLineNumbers(old: nil, new: nextNewLine)
            case .note:
                return .unnumbered
            }
        }
    }
}
