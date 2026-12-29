import Darwin
import Foundation

final class UsageLogStream {
    private enum Source {
        case plain(FileHandle)
        case compressed(ZstandardStreamDecoder)
    }

    private let source: Source

    init(_ file: URL) throws {
        guard let handle = RegularFileOpening.open(file) else { throw CocoaError(.fileReadNoSuchFile) }
        source = CodexRolloutFile.isCompressed(file) ? .compressed(try ZstandardStreamDecoder(decoding: handle)) : .plain(handle)
    }

    /// Returns 0 only at the end.
    func read(into buffer: UnsafeMutableRawBufferPointer) throws -> Int {
        switch source {
        case .plain(let handle): try Self.read(handle.fileDescriptor, into: buffer)
        case .compressed(let decoder): try decoder.decode(into: buffer)
        }
    }

    /// The bytes just before the position, leaving the stream at it, or nil when the content ends sooner.
    func bytes(before position: UsageLogPosition) throws -> LastBytes? {
        var lastBytes = LastBytes()
        var remaining = Int(position.byteOffset)
        if case .plain(let handle) = source {
            remaining = position.precedingByteCount
            guard lseek(handle.fileDescriptor, off_t(position.byteOffset) - off_t(remaining), SEEK_SET) >= 0 else { return nil }
        }
        let buffer = UnsafeMutableRawBufferPointer.allocate(byteCount: min(max(remaining, 1), 1 << 20), alignment: 16)
        defer { buffer.deallocate() }
        while remaining > 0 {
            try Task.checkCancellation()
            let byteCount = try read(into: UnsafeMutableRawBufferPointer(rebasing: buffer.prefix(remaining)))
            guard byteCount > 0 else { return nil }
            lastBytes.append(UnsafeRawBufferPointer(rebasing: buffer.prefix(byteCount)))
            remaining -= byteCount
        }
        return lastBytes
    }

    private static func read(_ descriptor: Int32, into buffer: UnsafeMutableRawBufferPointer) throws -> Int {
        while true {
            let byteCount = Darwin.read(descriptor, buffer.baseAddress, buffer.count)
            if byteCount >= 0 { return byteCount }
            guard errno == EINTR else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        }
    }
}
