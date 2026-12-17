import Foundation

struct CodexRolloutLogOpener {
    private static let openingAttempts = 3

    private struct Earlier {
        let base: CodexHistoryBase?
        let parts: [TranscriptLog.EarlierPart]
    }

    private var decodedCopy: TranscriptLog.DecodedCopy?
    private var earlier: Earlier?
    private var fileWithKnownBase: TranscriptFileFingerprint?

    mutating func open(_ file: URL) throws -> TranscriptLog {
        var attempt = 1
        while true {
            let current = CodexRolloutFile.current(for: file)
            do {
                return try open(current: current)
            } catch CocoaError.fileReadNoSuchFile, CocoaError.fileNoSuchFile {
                // Codex can swap the two forms between looking and opening.
                guard attempt < Self.openingAttempts, CodexRolloutFile.existsInEitherForm(file) else {
                    throw CocoaError(.fileReadNoSuchFile)
                }
                attempt += 1
            }
        }
    }

    private mutating func open(current file: URL) throws -> TranscriptLog {
        let handle = try FileHandle(forReadingFrom: file)
        let fingerprint = try TranscriptFileFingerprint(handle: handle)
        let earlierParts = try earlierParts(of: file, identifiedBy: fingerprint)
        guard CodexRolloutFile.isCompressed(file) else {
            decodedCopy = nil
            return TranscriptLog(handle, after: earlierParts)
        }
        if let decodedCopy, decodedCopy.sourceFingerprint == fingerprint { return TranscriptLog(decodedCopy, after: earlierParts) }
        let copy = try DecompressedRolloutCopy.make(of: handle)
        let decodedCopy = TranscriptLog.DecodedCopy(handle: copy.handle, byteCount: copy.byteCount, sourceFingerprint: fingerprint)
        self.decodedCopy = decodedCopy
        return TranscriptLog(decodedCopy, after: earlierParts)
    }

    private mutating func earlierParts(
        of file: URL, identifiedBy fingerprint: TranscriptFileFingerprint
    ) throws -> [TranscriptLog.EarlierPart] {
        if let earlier, fileWithKnownBase?.identifiesSameFile(as: fingerprint) == true { return earlier.parts }
        guard let head = CodexRolloutHead(file: file) else { return [] }
        let parts: [TranscriptLog.EarlierPart]
        if let earlier, earlier.base == head.historyBase {
            parts = earlier.parts
        } else {
            parts = try Self.parts(before: head.historyBase, of: file)
        }
        earlier = Earlier(base: head.historyBase, parts: parts)
        fileWithKnownBase = fingerprint
        return parts
    }

    private static func parts(before base: CodexHistoryBase?, of file: URL) throws -> [TranscriptLog.EarlierPart] {
        guard let base, let directory = CodexRolloutDirectory(containing: file) else { return [] }
        var parts: [TranscriptLog.EarlierPart] = []
        for ancestor in CodexRolloutLineage.ancestors(before: base, in: directory) {
            guard let part = try partIfIntact(of: ancestor) else { break }
            parts.insert(part, at: 0)
        }
        return parts
    }

    private static func partIfIntact(of ancestor: CodexRolloutLineage.Ancestor) throws -> TranscriptLog.EarlierPart? {
        let file = CodexRolloutFile.current(for: ancestor.file)
        guard var handle = RegularFileOpening.open(file) else { return nil }
        if CodexRolloutFile.isCompressed(file) {
            do {
                let copy = try DecompressedRolloutCopy.make(of: handle, upTo: ancestor.byteCount)
                guard copy.byteCount == ancestor.byteCount else { return nil }
                handle = copy.handle
            } catch ZstandardDecodingError.damaged {
                return nil
            }
        }
        try handle.seek(toOffset: ancestor.byteCount - 1)
        guard try handle.read(upToCount: 1) == Data("\n".utf8) else { return nil }
        return TranscriptLog.EarlierPart(handle: handle, byteCount: ancestor.byteCount)
    }
}
