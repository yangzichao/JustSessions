enum ProjectFileDiffSide: CaseIterable {
    case old
    case new

    func shows(_ line: ProjectFileDiff.Line) -> Bool {
        switch (self, line) {
        case (_, .context), (.old, .removed), (.new, .added): true
        default: false
        }
    }

    func providesTokens(for line: ProjectFileDiff.Line) -> Bool {
        switch (self, line) {
        case (.new, .context), (.old, .removed), (.new, .added): true
        default: false
        }
    }
}
