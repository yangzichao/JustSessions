import Foundation

final class ClaudeLiveSessionRecordCache: @unchecked Sendable {
    private struct Fingerprint: Equatable {
        let modificationDate: Date
        let byteCount: UInt64
        let fileNumber: UInt64

        init?(path: String) {
            guard let status = FileStatus(path: path), status.isRegularFile else { return nil }
            modificationDate = status.modificationDate
            byteCount = status.byteCount
            fileNumber = status.fileNumber
        }
    }

    private final class Entry {
        let fingerprint: Fingerprint
        let record: ClaudeLiveSessionRecord

        init(fingerprint: Fingerprint, record: ClaudeLiveSessionRecord) {
            self.fingerprint = fingerprint
            self.record = record
        }
    }

    private let entriesByPath = NSCache<NSString, Entry>()

    init() {
        entriesByPath.countLimit = 500
    }

    func record(inFile file: URL, read: (URL) -> ClaudeLiveSessionRecord?) -> ClaudeLiveSessionRecord? {
        let path = file.path
        guard let fingerprintBeforeReading = Fingerprint(path: path) else { return read(file) }
        if let entry = entriesByPath.object(forKey: path as NSString), entry.fingerprint == fingerprintBeforeReading {
            return entry.record
        }
        guard let record = read(file) else { return nil }
        entriesByPath.setObject(Entry(fingerprint: fingerprintBeforeReading, record: record), forKey: path as NSString)
        return record
    }
}
