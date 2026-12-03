import Foundation

enum TextLineStarts {
    private static let lineFeed = unichar(0x0A)

    static func utf16Offsets(in text: NSString) -> [Int] {
        var lineStarts = [0]
        var buffer = [unichar](repeating: 0, count: 16_384)
        var chunkStart = 0
        while chunkStart < text.length {
            let chunkLength = min(buffer.count, text.length - chunkStart)
            text.getCharacters(&buffer, range: NSRange(location: chunkStart, length: chunkLength))
            for offset in 0..<chunkLength where buffer[offset] == lineFeed {
                lineStarts.append(chunkStart + offset + 1)
            }
            chunkStart += chunkLength
        }
        if lineStarts.count > 1, lineStarts.last == text.length { lineStarts.removeLast() }
        return lineStarts
    }

    static func indexOfLine(containing location: Int, lineStarts: [Int]) -> Int {
        var lowerBound = 0
        var upperBound = lineStarts.count - 1
        while lowerBound < upperBound {
            let middle = (lowerBound + upperBound + 1) / 2
            if lineStarts[middle] <= location { lowerBound = middle } else { upperBound = middle - 1 }
        }
        return lowerBound
    }
}
