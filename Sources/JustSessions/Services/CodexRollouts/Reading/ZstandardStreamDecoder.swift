import Foundation
import libzstd

enum ZstandardDecodingError: LocalizedError {
    case outOfMemory
    case damaged

    var errorDescription: String? {
        switch self {
        case .outOfMemory: "There is not enough memory to decompress the session file."
        case .damaged: "The compressed session file is damaged or incomplete."
        }
    }
}

final class ZstandardStreamDecoder {
    private let file: FileHandle
    private let context: OpaquePointer
    private var input = Data()
    private var inputPosition = 0
    private var isBetweenFrames = false

    init(decoding file: FileHandle) throws {
        guard let context = ZSTD_createDCtx() else { throw ZstandardDecodingError.outOfMemory }
        self.file = file
        self.context = context
    }

    deinit {
        ZSTD_freeDCtx(context)
    }

    func read(upToCount byteCount: Int) throws -> Data {
        guard byteCount > 0 else { return Data() }
        var output = Data(count: byteCount)
        let decodedByteCount = try output.withUnsafeMutableBytes { try decode(into: $0) }
        if decodedByteCount < byteCount { output.removeSubrange(decodedByteCount...) }
        return output
    }

    private func decode(into output: UnsafeMutableRawBufferPointer) throws -> Int {
        var outputBuffer = ZSTD_outBuffer(dst: output.baseAddress, size: output.count, pos: 0)
        while outputBuffer.pos < outputBuffer.size {
            if inputPosition == input.count {
                input = try file.read(upToCount: ZSTD_DStreamInSize()) ?? Data()
                inputPosition = 0
            }
            let isAtEndOfFile = input.isEmpty
            if isAtEndOfFile, isBetweenFrames { break }
            let positionBeforeDecoding = outputBuffer.pos
            let result = input.withUnsafeBytes { bytes in
                var inputBuffer = ZSTD_inBuffer(src: bytes.baseAddress, size: bytes.count, pos: inputPosition)
                defer { inputPosition = inputBuffer.pos }
                return ZSTD_decompressStream(context, &outputBuffer, &inputBuffer)
            }
            guard ZSTD_isError(result) == 0 else { throw ZstandardDecodingError.damaged }
            isBetweenFrames = result == 0
            let hasNothingLeftToFlush = outputBuffer.pos == positionBeforeDecoding
            if isAtEndOfFile, hasNothingLeftToFlush, !isBetweenFrames { throw ZstandardDecodingError.damaged }
        }
        return outputBuffer.pos
    }
}
