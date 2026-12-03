import AppKit

struct ProjectFileDiffLineNumberGutter: LineNumberGutterContent {
    let lineStarts: [Int]
    let largestNumber: Int
    private let diff: ProjectFileDiff
    private let lineNumbers: [ProjectFileDiffLineNumbers]
    private let colors: ProjectFileDiffColors

    init(diff: ProjectFileDiff, shownText: NSAttributedString, colors: ProjectFileDiffColors) {
        self.diff = diff
        self.colors = colors
        lineStarts = TextLineStarts.utf16Offsets(in: shownText.string as NSString)
        lineNumbers = diff.lineNumbers
        largestNumber = lineNumbers.reduce(0) { largest, numbers in max(largest, numbers.old ?? 0, numbers.new ?? 0) }
    }

    var columnCount: Int { 2 }

    func numbers(ofLine lineIndex: Int) -> [Int?] {
        [lineNumbers[lineIndex].old, lineNumbers[lineIndex].new]
    }

    func surface(ofLine lineIndex: Int) -> NSColor? {
        ProjectFileDiffShownLine(diff.lines[lineIndex], colors: colors).background
    }
}
