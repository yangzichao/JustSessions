import Darwin
import Foundation
import libzstd

enum ZstandardDecodingError: LocalizedError {
    case outOfMemory
    case damaged

    var errorDescription: String? {
        switch self {
        case .outOfMemory: AppLocalization.string("There is not enough memory to decompress the session file.")
        case .damaged: AppLocalization.string("The compressed session file is damaged or incomplete.")
        }
    }
}

final class ZstandardStreamDecoder {
    private let file: FileHandle
    private let context: OpaquePointer
    private let input: UnsafeMutableRawBufferPointer
    private var inputByteCount = 0
    private var inputPosition = 0
    private var isBetweenFrames = false

    init(decoding file: FileHandle) throws {
        guard let context = ZSTD_createDCtx() else { throw ZstandardDecodingError.outOfMemory }
        self.file = file
        self.context = context
        input = .allocate(byteCount: ZSTD_DStreamInSize(), alignment: 1)
    }

    deinit {
        ZSTD_freeDCtx(context)
        input.deallocate()
    }

    func read(upToCount byteCount: Int) throws -> Data {
        guard byteCount > 0 else { return Data() }
        var output = Data(count: byteCount)
        let decodedByteCount = try output.withUnsafeMutableBytes { try decode(into: $0) }
        if decodedByteCount < byteCount { output.removeSubrange(decodedByteCount...) }
        return output
    }

    /// Fills `output`, or as much of it as is left to decode.
    func decode(into output: UnsafeMutableRawBufferPointer) throws -> Int {
        var outputBuffer = ZSTD_outBuffer(dst: output.baseAddress, size: output.count, pos: 0)
        while outputBuffer.pos < outputBuffer.size {
            if inputPosition == inputByteCount {
                inputByteCount = try readInput()
                inputPosition = 0
            }
            let isAtEndOfFile = inputByteCount == 0
            if isAtEndOfFile, isBetweenFrames { break }
            let positionBeforeDecoding = outputBuffer.pos
            var inputBuffer = ZSTD_inBuffer(src: input.baseAddress, size: inputByteCount, pos: inputPosition)
            let result = ZSTD_decompressStream(context, &outputBuffer, &inputBuffer)
            inputPosition = inputBuffer.pos
            guard ZSTD_isError(result) == 0 else { throw ZstandardDecodingError.damaged }
            isBetweenFrames = result == 0
            let hasNothingLeftToFlush = outputBuffer.pos == positionBeforeDecoding
            if isAtEndOfFile, hasNothingLeftToFlush, !isBetweenFrames { throw ZstandardDecodingError.damaged }
        }
        return outputBuffer.pos
    }

    private func readInput() throws -> Int {
        while true {
            let byteCount = Darwin.read(file.fileDescriptor, input.baseAddress, input.count)
            if byteCount >= 0 { return byteCount }
            guard errno == EINTR else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        }
    }
}
