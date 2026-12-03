import AppKit

@MainActor
protocol LineNumberGutterContent {
    var lineStarts: [Int] { get }
    var columnCount: Int { get }
    var largestNumber: Int { get }
    func numbers(ofLine lineIndex: Int) -> [Int?]
    func surface(ofLine lineIndex: Int) -> NSColor?
}
