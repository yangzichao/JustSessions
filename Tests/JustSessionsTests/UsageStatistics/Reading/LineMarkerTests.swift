import Foundation
import Testing

@testable import JustSessions

struct LineMarkerTests {
    private static let marker = LineMarker("\"output_tokens\":", rareBytes: (UInt8(ascii: "_"), UInt8(ascii: "k")))

    @Test(arguments: 0..<70)
    func theMarkerIsFoundAtEveryOffset(offset: Int) {
        for bytesAfter in [0, 1, 15, 40] {
            let line =
                String(repeating: "_k", count: offset / 2 + 1).prefix(offset) + "\"output_tokens\":"
                + String(repeating: "k_", count: bytesAfter)
            #expect(isFound(in: String(line)))
        }
    }

    @Test(arguments: ["", "\"output_tokens\"", "output_tokens\":", String(repeating: "\"output_tokens;\":", count: 9)])
    func otherTextIsNot(line: String) {
        #expect(!isFound(in: line))
    }

    private func isFound(in line: String) -> Bool {
        Array(line.utf8).withUnsafeBytes { Self.marker.isFound(in: $0) }
    }
}
