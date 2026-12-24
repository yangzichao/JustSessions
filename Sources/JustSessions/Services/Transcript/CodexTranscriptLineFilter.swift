import Foundation

/// Checks the start of a line so events and tool outputs, usually most of a rollout's bytes,
/// are skipped without JSON parsing. Only Codex's own layout is judged this way:
/// `{"timestamp":…,"type":"…","payload":{"type":"…"`, where the record's `type` comes before anything nested
/// (Codex puts an `ordinal` number between). Any other line is parsed.
enum CodexTranscriptLineFilter {
    static let headByteCount = 512

    static func mightContainTranscriptItem(_ line: Data) -> Bool {
        line.withUnsafeBytes { mightContainTranscriptItem(startingWith: $0.prefix(headByteCount)) }
    }

    private static func mightContainTranscriptItem(startingWith head: Slice<UnsafeRawBufferPointer>) -> Bool {
        var rest = head
        guard rest.skip("{\"timestamp\":"), rest.skipUnnested(to: ",\"type\":\""), let recordType = rest.takePlainString() else {
            return true
        }
        if recordType.elementsEqual("compacted".utf8) { return true }
        guard recordType.elementsEqual("response_item".utf8) else { return false }
        guard rest.skip(",\"payload\":{\"type\":\""), let payloadType = rest.takePlainString() else { return true }
        return payloadType.elementsEqual("message".utf8) || payloadType.elementsEqual("function_call".utf8)
            || payloadType.elementsEqual("custom_tool_call".utf8)
    }
}

extension Slice<UnsafeRawBufferPointer> {
    fileprivate mutating func skip(_ expected: StaticString) -> Bool {
        let expectedBytes = UnsafeBufferPointer(start: expected.utf8Start, count: expected.utf8CodeUnitCount)
        guard starts(with: expectedBytes) else { return false }
        self = dropFirst(expectedBytes.count)
        return true
    }

    fileprivate mutating func skipUnnested(to marker: StaticString) -> Bool {
        var rest = self
        while let byte = rest.first {
            if byte == marker.utf8Start.pointee, rest.skip(marker) {
                self = rest
                return true
            }
            guard byte != UInt8(ascii: "{"), byte != UInt8(ascii: "[") else { return false }
            rest = rest.dropFirst()
        }
        return false
    }

    fileprivate mutating func takePlainString() -> Self? {
        guard let end = firstIndex(where: { $0 == UInt8(ascii: "\"") || $0 == UInt8(ascii: "\\") }), self[end] == UInt8(ascii: "\"")
        else { return nil }
        let string = self[..<end]
        self = self[index(after: end)...]
        return string
    }
}
