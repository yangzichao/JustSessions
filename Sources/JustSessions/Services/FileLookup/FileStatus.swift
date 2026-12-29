import Darwin
import Foundation

/// `lstat` rather than `FileManager.attributesOfItem`, which also reads each of the file's extended attributes and
/// takes about 40 times as long. Like it, this describes a symbolic link itself, not what it leads to.
struct FileStatus {
    let isRegularFile: Bool
    let isFolder: Bool
    let byteCount: UInt64
    let modificationDate: Date
    let creationDate: Date
    let device: UInt64
    let fileNumber: UInt64

    init?(of file: URL) {
        self.init(path: file.path)
    }

    init?(path: String) {
        var status = stat()
        guard lstat(path, &status) == 0 else { return nil }
        isRegularFile = status.st_mode & S_IFMT == S_IFREG
        isFolder = status.st_mode & S_IFMT == S_IFDIR
        byteCount = UInt64(max(0, status.st_size))
        modificationDate = Self.date(status.st_mtimespec)
        creationDate = Self.date(status.st_birthtimespec)
        device = UInt64(UInt32(bitPattern: status.st_dev))
        fileNumber = status.st_ino
    }

    /// Adds up in the same order as Foundation, so the result equals the dates it reads to the last bit.
    private static func date(_ time: timespec) -> Date {
        Date(
            timeIntervalSinceReferenceDate: Double(time.tv_sec) - Date.timeIntervalBetween1970AndReferenceDate
                + Double(time.tv_nsec) * 1e-9)
    }
}
