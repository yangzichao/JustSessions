import Darwin
import Foundation

/// Compressed bytes can't be read from the middle, so a reader that goes back and forth reads a decompressed copy. The
/// copy has no name on disk and is gone once its last handle closes.
enum DecompressedRolloutCopy {
    private static let chunkByteCount = 1 << 20

    static func make(of compressedFile: FileHandle, upTo byteLimit: UInt64 = .max) throws -> (handle: FileHandle, byteCount: UInt64) {
        let decoder = try ZstandardStreamDecoder(decoding: compressedFile)
        let copy = try makeUnnamedFile()
        let chunk = UnsafeMutableRawBufferPointer.allocate(byteCount: chunkByteCount, alignment: 1)
        defer { chunk.deallocate() }
        var byteCount: UInt64 = 0
        while byteCount < byteLimit {
            try Task.checkCancellation()
            let wantedByteCount = Int(min(UInt64(chunkByteCount), byteLimit - byteCount))
            let decodedByteCount = try decoder.decode(into: UnsafeMutableRawBufferPointer(rebasing: chunk[..<wantedByteCount]))
            if decodedByteCount == 0 { break }
            try autoreleasepool {
                try copy.write(contentsOf: Data(bytesNoCopy: chunk.baseAddress!, count: decodedByteCount, deallocator: .none))
            }
            byteCount += UInt64(decodedByteCount)
        }
        return (copy, byteCount)
    }

    private static func makeUnnamedFile() throws -> FileHandle {
        let template = FileManager.default.temporaryDirectory.appendingPathComponent("JustSessions-rollout-XXXXXX").path
        var path = Array(template.utf8CString)
        // Close-on-exec, or a tab's CLI would keep the copy, and the space it takes, until it ends.
        let descriptor = mkostemp(&path, O_CLOEXEC)
        guard descriptor >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        unlink(path)
        return FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
    }
}
