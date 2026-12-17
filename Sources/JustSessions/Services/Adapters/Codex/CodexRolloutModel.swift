import Foundation

/// A long turn writes megabytes after its `turn_context`, so the line is looked for from the end backwards, a chunk at
/// a time, as raw bytes; only the line found is parsed. A compressed rollout has to be read from its start.
enum CodexRolloutModel {
    static let chunkByteCount = 1 << 20
    private static let marker = Data(#""type":"turn_context""#.utf8)
    private static let overlapFindingMarkerCutByChunkBoundary = UInt64(marker.count)
    private static let newline = UInt8(ascii: "\n")

    /// A fork that had no turn of its own yet last used its parent's model.
    static func latest(in file: URL, continuing ancestors: [CodexRolloutLineage.Ancestor]) -> SessionModel? {
        if let model = latest(in: file) { return model }
        for ancestor in ancestors {
            if let model = latest(in: ancestor.file, upTo: ancestor.byteCount) { return model }
        }
        return nil
    }

    static func latest(in file: URL, upTo byteLimit: UInt64 = .max) -> SessionModel? {
        let file = CodexRolloutFile.current(for: file)
        return CodexRolloutFile.isCompressed(file)
            ? latest(inCompressed: file, upTo: byteLimit) : latest(inPlain: file, upTo: byteLimit)
    }

    private static func latest(inCompressed file: URL, upTo byteLimit: UInt64) -> SessionModel? {
        guard let stream = CodexRolloutStream(file: file) else { return nil }
        var latest: SessionModel?
        var unfinishedLine = Data()
        var remainingByteCount = byteLimit
        while remainingByteCount > 0 {
            let isAtEnd = autoreleasepool {
                let byteCount = Int(min(UInt64(chunkByteCount), remainingByteCount))
                guard let chunk = try? stream.read(upToCount: byteCount), !chunk.isEmpty else { return true }
                remainingByteCount -= UInt64(chunk.count)
                guard let lastNewline = chunk.lastIndex(of: newline) else {
                    unfinishedLine.append(chunk)
                    return false
                }
                unfinishedLine.append(chunk[...lastNewline])
                latest = lastModel(inWholeLines: unfinishedLine) ?? latest
                unfinishedLine = Data(chunk[(lastNewline + 1)...])
                return false
            }
            if isAtEnd { break }
        }
        return lastModel(inWholeLines: unfinishedLine) ?? latest
    }

    private static func lastModel(inWholeLines lines: Data) -> SessionModel? {
        var rangeEnd = lines.endIndex
        while let found = lines.range(of: marker, options: .backwards, in: lines.startIndex..<rangeEnd) {
            let start = lines[..<found.lowerBound].lastIndex(of: newline).map { $0 + 1 } ?? lines.startIndex
            let end = lines[found.upperBound...].firstIndex(of: newline) ?? lines.endIndex
            if let model = model(inLine: Data(lines[start..<end])) { return model }
            rangeEnd = found.lowerBound
        }
        return nil
    }

    private static func latest(inPlain file: URL, upTo byteLimit: UInt64) -> SessionModel? {
        guard let handle = try? FileHandle(forReadingFrom: file) else { return nil }
        defer { try? handle.close() }
        guard let fileSize = try? handle.seekToEnd(), fileSize > 0 else { return nil }
        let size = min(fileSize, byteLimit)
        var searchEnd = size
        while searchEnd > 0 {
            let chunkStart = searchEnd > UInt64(chunkByteCount) ? searchEnd - UInt64(chunkByteCount) : 0
            let readEnd = min(size, searchEnd + overlapFindingMarkerCutByChunkBoundary)
            guard let chunk = read(handle, from: chunkStart, to: readEnd) else { return nil }
            var rangeEnd = chunk.endIndex
            while let found = chunk.range(of: marker, options: .backwards, in: chunk.startIndex..<rangeEnd) {
                let offset = chunkStart + UInt64(found.lowerBound - chunk.startIndex)
                if let model = line(around: offset, of: handle, size: size).flatMap(model(inLine:)) { return model }
                rangeEnd = found.lowerBound
            }
            searchEnd = chunkStart
        }
        return nil
    }

    private static func model(inLine line: Data) -> SessionModel? {
        guard let record = ConversationMetadata.object(from: line),
            record["type"] as? String == "turn_context",
            let payload = record["payload"] as? [String: Any]
        else { return nil }
        return SessionModel(id: payload["model"] as? String, effort: payload["effort"] as? String)
    }

    private static func line(around offset: UInt64, of handle: FileHandle, size: UInt64) -> Data? {
        var start = offset
        while start > 0 {
            let from = start > UInt64(chunkByteCount) ? start - UInt64(chunkByteCount) : 0
            guard let before = read(handle, from: from, to: start) else { return nil }
            if let newlineIndex = before.lastIndex(of: newline) {
                start = from + UInt64(newlineIndex - before.startIndex) + 1
                break
            }
            start = from
        }
        var end = offset
        while end < size {
            let to = min(size, end + UInt64(chunkByteCount))
            guard let after = read(handle, from: end, to: to) else { return nil }
            if let newlineIndex = after.firstIndex(of: newline) {
                end += UInt64(newlineIndex - after.startIndex)
                break
            }
            end = to
        }
        return read(handle, from: start, to: end)
    }

    private static func read(_ handle: FileHandle, from start: UInt64, to end: UInt64) -> Data? {
        guard end > start else { return Data() }
        return autoreleasepool {
            guard (try? handle.seek(toOffset: start)) != nil else { return nil }
            return try? handle.read(upToCount: Int(end - start))
        }
    }
}
