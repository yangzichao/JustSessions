import AppKit

struct LineNumberGutterRow {
    let lineIndex: Int
    let frame: NSRect
    let numbers: [Int?]
    let surface: NSColor?
}
