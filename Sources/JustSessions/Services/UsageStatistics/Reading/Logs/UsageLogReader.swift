import Darwin
import Foundation

/// Reads the responses of a file that a CLI only adds lines to, starting after the lines read before.
enum UsageLogReader {
    struct Reading {
        let position: UsageLogPosition
        let responses: [ResponseUsage]
    }

    private static let largestFirstBufferByteCount = 1 << 20

    static func read<Parser: UsageLineParser>(
        _ file: URL, from position: UsageLogPosition?, parser makeParser: (CodexUsageContext?) -> Parser
    ) throws -> Reading {
        if let position, position.byteOffset > 0 {
            let stream = try UsageLogStream(file)
            if let lastBytes = try stream.bytes(before: position), lastBytes.checksum == position.precedingChecksum {
                return try read(
                    stream, startingAt: position.byteOffset, after: lastBytes, parser: makeParser(position.codexContext),
                    expectedByteCount: 0)
            }
        }
        return try read(
            UsageLogStream(file), startingAt: 0, after: LastBytes(), parser: makeParser(nil),
            expectedByteCount: Int(clamping: FileStatus(of: file)?.byteCount ?? 0))
    }

    private static func read<Parser: UsageLineParser>(
        _ stream: UsageLogStream, startingAt startOffset: Int64, after precedingBytes: LastBytes, parser: Parser, expectedByteCount: Int
    ) throws -> Reading {
        var parser = parser
        var lastBytes = precedingBytes
        var offset = startOffset
        var collector = ResponseUsageCollector()
        var buffer = LineBuffer(byteCount: min(max(expectedByteCount + 1, 1 << 16), largestFirstBufferByteCount))
        defer { buffer.deallocate() }

        while try buffer.fill(from: stream) {
            try Task.checkCancellation()
            let completeLines = buffer.takeCompleteLines { parser.read($0, into: &collector) }
            lastBytes.append(completeLines)
            offset += Int64(completeLines.count)
            buffer.discardTakenLines()
        }
        let position = UsageLogPosition(
            byteOffset: offset, precedingByteCount: lastBytes.count, precedingChecksum: lastBytes.checksum,
            codexContext: parser.codexContext)
        // Counted now and read again with its line break, which changes nothing: a response is counted once.
        if !buffer.unfinishedLine.isEmpty { parser.read(buffer.unfinishedLine, into: &collector) }
        return Reading(position: position, responses: collector.responses)
    }
}
