extension ProjectFileDiff {
    var firstLineOfFile: String? {
        guard case .hunk(let header) = lines.first,
            let startLines = header.firstMatch(of: /^@@ -(\d+)(?:,\d+)? \+(\d+)/)
        else { return nil }
        let firstHunkLines = lines.dropFirst().prefix { line in
            if case .hunk = line { false } else { true }
        }
        let newStartsTheFile = startLines.output.2 == "1"
        let oldStartsTheFile = startLines.output.1 == "1"
        if newStartsTheFile, let line = firstHunkLines.first(where: { ProjectFileDiffSide.new.shows($0) }) { return line.codeText }
        if oldStartsTheFile, let line = firstHunkLines.first(where: { ProjectFileDiffSide.old.shows($0) }) { return line.codeText }
        return nil
    }
}
