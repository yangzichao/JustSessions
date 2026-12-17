import Darwin
import Foundation

struct SessionMessageTextResumeState: Sendable, Codable, Equatable {
    let device: Int32
    let inode: UInt64
    let byteCount: UInt64
    let digest: Data
    let earlierRecordCount: Int
    let finalPageRecord: Int
    let finalPageByteOffset: UInt64
    let committedEntryCount: Int
    let pageLimits: [Int]

    static func pageLimits(of limits: TranscriptPageLimits) -> [Int] {
        [
            limits.targetEntryCount, limits.maximumRecordCount, limits.targetByteCount, limits.maximumRecordByteCount,
            limits.maximumTextLength,
        ]
    }

    func isConsistent(with text: SessionMessageText) -> Bool {
        guard digest.count == CRC32Checksum.byteCount, earlierRecordCount >= 0, finalPageRecord >= 0, finalPageByteOffset <= byteCount,
            (0...text.entries.count).contains(committedEntryCount)
        else { return false }
        let committedLast = text.entries[..<committedEntryCount].last.map { TranscriptPageIdentity.record(for: $0.id) }
        let finalPageFirst = text.entries[committedEntryCount...].first.map { TranscriptPageIdentity.record(for: $0.id) }
        let finalPageSourceRecord = finalPageRecord - earlierRecordCount
        return committedLast.map { $0 < finalPageSourceRecord } ?? true
            && finalPageFirst.map { $0 >= finalPageSourceRecord } ?? true
    }
}

enum CodexSessionTextResumer {
    static let maximumResumedByteCount: UInt64 = 64 << 20
    private static let chunkByteCount = 1 << 20

    static func read(
        _ file: URL, resuming saved: SessionMessageTextCache.ResumableText, limits: TranscriptPageLimits
    ) throws -> SessionMessageTextRead? {
        let state = saved.state
        var opener = CodexRolloutLogOpener()
        let log = try opener.open(file)
        let fingerprint = try log.fingerprint()
        let byteCount = fingerprint.byteCount
        let resumeOffset = state.finalPageByteOffset
        guard state.pageLimits == SessionMessageTextResumeState.pageLimits(of: limits),
            fingerprint.device == state.device, fingerprint.inode == state.inode, byteCount > state.byteCount,
            resumeOffset <= state.byteCount, byteCount - resumeOffset <= maximumResumedByteCount
        else { return nil }

        let tail = try bytes(of: log, from: resumeOffset, count: Int(byteCount - resumeOffset))
        var hasher = CRC32Checksum()
        try hash(log, upTo: resumeOffset, into: &hasher)
        var savedBytesHasher = hasher
        tail.withUnsafeBytes {
            savedBytesHasher.update(bufferPointer: UnsafeRawBufferPointer(rebasing: $0[..<Int(state.byteCount - resumeOffset)]))
        }
        guard savedBytesHasher.finalize() == state.digest else { return nil }
        tail.withUnsafeBytes { hasher.update(bufferPointer: $0) }

        let recordStarts = recordStarts(in: tail)
        let firstRecord = state.finalPageRecord
        let decoder = TranscriptRecordDecoder(provider: .codex, maximumTextLength: limits.maximumTextLength, decodesImages: false)
        var entries = Array(saved.text.entries[..<state.committedEntryCount])
        var committedEntryCount = entries.count
        var finalPageRecord = firstRecord
        var decodedRecordCount = 0
        var request = TranscriptPageRequest.after(firstRecord)
        while true {
            let page = try TranscriptPageReader.read(
                request, recordCount: firstRecord + recordStarts.count, limits: limits,
                sourceID: { $0 - state.earlierRecordCount },
                decode: { position in
                    guard position >= firstRecord else { return ([], 0) }
                    let tailRecord = position - firstRecord
                    let range = recordStarts[tailRecord]..<(tailRecord + 1 < recordStarts.count ? recordStarts[tailRecord + 1] : tail.count)
                    return autoreleasepool {
                        let data = range.count <= limits.maximumRecordByteCount ? Data(tail[range]) : nil
                        return decoder.pageEntries(from: data) { Data(tail[range.prefix($0)]) }
                    }
                }
            ).preparingMarkdown()
            finalPageRecord = page.records.lowerBound
            committedEntryCount = entries.count
            entries += SessionMessageTextReader.searchedEntries(in: page)
            decodedRecordCount += page.records.count
            guard page.hasLater else { break }
            request = .after(page.records.upperBound)
        }
        guard try log.fingerprint().byteCount >= byteCount else { throw TranscriptPagingError.sourceChanged }
        let resumeState = SessionMessageTextResumeState(
            device: fingerprint.device, inode: fingerprint.inode, byteCount: byteCount, digest: hasher.finalize(),
            earlierRecordCount: state.earlierRecordCount, finalPageRecord: finalPageRecord,
            finalPageByteOffset: resumeOffset + UInt64(recordStarts[finalPageRecord - firstRecord]),
            committedEntryCount: committedEntryCount, pageLimits: state.pageLimits
        )
        return SessionMessageTextRead(
            text: SessionMessageText(entries: entries), resumeState: resumeState, resumed: true,
            decodedRecordCount: decodedRecordCount, sourceByteCount: byteCount
        )
    }

    static func state(
        of log: TranscriptLog, indexedAs indexFingerprint: TranscriptFileFingerprint, indexedDigest: Data? = nil,
        earlierRecordCount: Int = 0, finalPageRecord: Int, finalPageByteOffset: UInt64,
        committedEntryCount: Int, limits: TranscriptPageLimits
    ) throws -> SessionMessageTextResumeState? {
        let digest: Data
        if let indexedDigest {
            guard indexedDigest.count == CRC32Checksum.byteCount else { return nil }
            digest = indexedDigest
        } else {
            var hasher = CRC32Checksum()
            do {
                try hash(log, upTo: indexFingerprint.byteCount, into: &hasher)
            } catch TranscriptPagingError.sourceChanged {
                return nil
            }
            digest = hasher.finalize()
        }
        guard (try? log.fingerprint()) == indexFingerprint else { return nil }
        return SessionMessageTextResumeState(
            device: indexFingerprint.device, inode: indexFingerprint.inode, byteCount: indexFingerprint.byteCount,
            digest: digest, earlierRecordCount: earlierRecordCount, finalPageRecord: finalPageRecord,
            finalPageByteOffset: finalPageByteOffset, committedEntryCount: committedEntryCount,
            pageLimits: SessionMessageTextResumeState.pageLimits(of: limits)
        )
    }

    private static func recordStarts(in bytes: [UInt8]) -> [Int] {
        guard !bytes.isEmpty else { return [] }
        var starts = [0]
        bytes.withUnsafeBytes { buffer in
            guard let base = buffer.baseAddress else { return }
            var offset = 0
            while offset < buffer.count, let newline = memchr(base + offset, Int32(UInt8(ascii: "\n")), buffer.count - offset) {
                offset = base.distance(to: UnsafeRawPointer(newline)) + 1
                if offset < buffer.count { starts.append(offset) }
            }
        }
        return starts
    }

    private static func bytes(of log: TranscriptLog, from offset: UInt64, count: Int) throws -> [UInt8] {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(count)
        try forEachChunk(of: log, from: offset, to: offset + UInt64(count)) { bytes.append(contentsOf: $0) }
        return bytes
    }

    private static func hash(_ log: TranscriptLog, upTo byteCount: UInt64, into hasher: inout CRC32Checksum) throws {
        try forEachChunk(of: log, from: 0, to: byteCount) { hasher.update(data: $0) }
    }

    private static func forEachChunk(of log: TranscriptLog, from start: UInt64, to end: UInt64, _ body: (Data) -> Void) throws {
        var offset = start
        while offset < end {
            try Task.checkCancellation()
            let byteCount = Int(min(UInt64(chunkByteCount), end - offset))
            try autoreleasepool {
                let chunk = try log.read(at: offset, upToCount: byteCount)
                guard chunk.count == byteCount else { throw TranscriptPagingError.sourceChanged }
                body(chunk)
            }
            offset += UInt64(byteCount)
        }
    }
}
