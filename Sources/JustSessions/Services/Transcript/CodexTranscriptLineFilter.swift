import Foundation

/// Tells from the start of a line what it adds to the transcript, so events and tool outputs, usually most of a
/// rollout's bytes, and compactions, which carry the whole conversation they replace, need no JSON parsing.
/// Only Codex's own layout is judged this way:
/// `{"timestamp":…,"type":"…","payload":{"type":"…"`, where the record's `type` comes before anything nested
/// (Codex puts an `ordinal` number between). Any other line is parsed.
enum CodexTranscriptLineFilter {
    enum Verdict: Equatable {
        case showsNothing
        case showsCompactionNote(timestamp: Date?)
        case needsParsing
    }

    static let headByteCount = 512

    static func verdict(on line: Data) -> Verdict {
        line.withUnsafeBytes { verdict(onLineStartingWith: $0.prefix(headByteCount)) }
    }

    private static func verdict(onLineStartingWith head: Slice<UnsafeRawBufferPointer>) -> Verdict {
        var rest = head
        guard rest.skip("{\"timestamp\":") else { return .needsParsing }
        var timestampValue = rest
        guard rest.skipUnnested(to: ",\"type\":\""), let recordType = rest.takePlainString() else { return .needsParsing }
        if recordType.elementsEqual("compacted".utf8) {
            guard timestampValue.skip("\""), let timestamp = timestampValue.takePlainString() else { return .needsParsing }
            return .showsCompactionNote(timestamp: ConversationMetadata.date(String(decoding: timestamp, as: UTF8.self)))
        }
        guard recordType.elementsEqual("response_item".utf8) else { return .showsNothing }
        guard rest.skip(",\"payload\":{\"type\":\""), let payloadType = rest.takePlainString() else { return .needsParsing }
        let isShown =
            payloadType.elementsEqual("message".utf8) || payloadType.elementsEqual("function_call".utf8)
            || payloadType.elementsEqual("custom_tool_call".utf8)
        return isShown ? .needsParsing : .showsNothing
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
