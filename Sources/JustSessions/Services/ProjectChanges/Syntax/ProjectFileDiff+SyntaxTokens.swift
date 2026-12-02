import SyntaxTint

extension ProjectFileDiff {
    func withSyntaxTokens(forFileAt path: String) -> ProjectFileDiff {
        guard let language = SyntaxLanguage.forFile(named: path, firstLine: firstLineOfFile) else { return self }
        var lineTextTokens = Array(repeating: [SyntaxToken](), count: lines.count)
        for hunkLineIndices in hunksLineIndices {
            for side in ProjectFileDiffSide.allCases {
                let sideLineIndices = hunkLineIndices.filter { side.shows(lines[$0]) }
                let sideTokens = SyntaxTokenLineSplitter.tokensByLine(
                    of: sideLineIndices.compactMap { lines[$0].codeText }, in: language)
                for (lineIndex, tokens) in zip(sideLineIndices, sideTokens) where side.providesTokens(for: lines[lineIndex]) {
                    lineTextTokens[lineIndex] = tokens
                }
            }
        }
        return ProjectFileDiff(lines: lines, isBinary: isBinary, isTruncated: isTruncated, lineTextTokens: lineTextTokens)
    }

    private var hunksLineIndices: [[Int]] {
        lines.indices.reduce(into: [[Int]]()) { hunks, lineIndex in
            switch lines[lineIndex] {
            case .hunk: hunks.append([])
            case .context, .added, .removed:
                if hunks.isEmpty { hunks.append([]) }
                hunks[hunks.count - 1].append(lineIndex)
            case .note: break
            }
        }
    }
}

extension ProjectFileDiff.Line {
    var codeText: String? {
        switch self {
        case .context(let text), .added(let text), .removed(let text): text
        case .hunk, .note: nil
        }
    }
}
