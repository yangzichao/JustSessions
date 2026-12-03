import AppKit

struct CodeLineNumbers: LineNumberGutterContent {
    let lineStarts: [Int]

    init(text: String) {
        lineStarts = TextLineStarts.utf16Offsets(in: text as NSString)
    }

    var columnCount: Int { 1 }
    var largestNumber: Int { lineStarts.count }

    func numbers(ofLine lineIndex: Int) -> [Int?] { [lineIndex + 1] }

    func surface(ofLine lineIndex: Int) -> NSColor? { nil }
}
