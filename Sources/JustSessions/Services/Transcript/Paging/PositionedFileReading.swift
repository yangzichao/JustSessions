import Darwin
import Foundation

enum PositionedFileReading {
    static func read(_ handle: FileHandle, at offset: UInt64, upToCount byteCount: Int) throws -> Data {
        guard byteCount > 0, let buffer = malloc(byteCount) else { return Data() }
        let descriptor = handle.fileDescriptor
        var filledByteCount = 0
        while filledByteCount < byteCount {
            let count = pread(
                descriptor, buffer + filledByteCount, byteCount - filledByteCount, off_t(offset) + off_t(filledByteCount))
            if count < 0, errno == EINTR { continue }
            guard count >= 0 else {
                let code = POSIXErrorCode(rawValue: errno) ?? .EIO
                free(buffer)
                throw POSIXError(code)
            }
            if count == 0 { break }
            filledByteCount += count
        }
        return Data(bytesNoCopy: buffer, count: filledByteCount, deallocator: .free)
    }
}
