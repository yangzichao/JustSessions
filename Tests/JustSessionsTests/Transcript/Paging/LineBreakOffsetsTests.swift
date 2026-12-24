import Testing

@testable import JustSessions

struct LineBreakOffsetsTests {
    @Test(arguments: ["", "\n", "no line break", "a\n\nb\r\n", "\n\n\n", "你好\n🐈"])
    func everyLineBreakIsFoundInOrder(_ text: String) {
        let bytes = Array(text.utf8)
        var offsets: [Int] = []
        bytes.withUnsafeBytes { LineBreakOffsets.forEach(in: $0) { offsets.append($0) } }
        #expect(offsets == bytes.indices.filter { bytes[$0] == 10 })
    }
}
