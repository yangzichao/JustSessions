import Foundation

struct TranscriptLog {
    struct EarlierPart {
        let handle: FileHandle
        let byteCount: UInt64
    }

    struct DecodedCopy {
        let handle: FileHandle
        let byteCount: UInt64
        let sourceFingerprint: TranscriptFileFingerprint
    }

    private enum OwnPart {
        case file(FileHandle)
        case decodedCopy(DecodedCopy)
    }

    private let earlierParts: [EarlierPart]
    private let ownPart: OwnPart
    let earlierByteCount: UInt64

    init(file: URL) throws {
        self.init(try FileHandle(forReadingFrom: file))
    }

    init(_ handle: FileHandle, after earlierParts: [EarlierPart] = []) {
        self.init(ownPart: .file(handle), after: earlierParts)
    }

    init(_ decodedCopy: DecodedCopy, after earlierParts: [EarlierPart] = []) {
        self.init(ownPart: .decodedCopy(decodedCopy), after: earlierParts)
    }

    private init(ownPart: OwnPart, after earlierParts: [EarlierPart]) {
        self.ownPart = ownPart
        self.earlierParts = earlierParts
        earlierByteCount = earlierParts.reduce(0) { $0 + $1.byteCount }
    }

    func fingerprint() throws -> TranscriptFileFingerprint {
        switch ownPart {
        case .file(let handle): try TranscriptFileFingerprint(handle: handle).lengthened(by: earlierByteCount)
        case .decodedCopy(let copy): copy.sourceFingerprint.withByteCount(earlierByteCount + copy.byteCount)
        }
    }

    func read(at offset: UInt64, upToCount byteCount: Int) throws -> Data {
        var partStart: UInt64 = 0
        var data = Data()
        for part in earlierParts {
            let partEnd = partStart + part.byteCount
            defer { partStart = partEnd }
            let position = offset + UInt64(data.count)
            guard position < partEnd, data.count < byteCount else { continue }
            let wantedByteCount = min(byteCount - data.count, Int(partEnd - position))
            let read = try Self.read(part.handle, at: position - partStart, upToCount: wantedByteCount)
            guard read.count == wantedByteCount else { throw TranscriptPagingError.sourceChanged }
            data.append(read)
        }
        guard data.count < byteCount else { return data }
        let position = offset + UInt64(data.count) - earlierByteCount
        let own = try Self.read(ownHandle, at: position, upToCount: byteCount - data.count)
        guard !data.isEmpty else { return own }
        data.append(own)
        return data
    }

    private var ownHandle: FileHandle {
        switch ownPart {
        case .file(let handle): handle
        case .decodedCopy(let copy): copy.handle
        }
    }

    private static func read(_ handle: FileHandle, at offset: UInt64, upToCount byteCount: Int) throws -> Data {
        try handle.seek(toOffset: offset)
        return try handle.read(upToCount: byteCount) ?? Data()
    }
}
