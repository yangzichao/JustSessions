import Foundation

enum ThisMacProjectFileReading {
    static func bytes(of path: String, upTo byteLimit: Int) throws -> ProjectFileBytes {
        let fileURL = URL(fileURLWithPath: path)
        let handle: FileHandle
        do {
            handle = try FileHandle(forReadingFrom: fileURL)
        } catch CocoaError.fileReadNoSuchFile, CocoaError.fileNoSuchFile {
            throw ProjectFileReadingError.missingFile(path)
        } catch CocoaError.fileReadNoPermission {
            throw ProjectFileReadingError.noPermission(path)
        }
        defer { try? handle.close() }
        let data = try handle.read(upToCount: byteLimit) ?? Data()
        let byteCount = try handle.seekToEnd()
        return ProjectFileBytes(data: data, byteCount: max(Int64(byteCount), Int64(data.count)))
    }
}
