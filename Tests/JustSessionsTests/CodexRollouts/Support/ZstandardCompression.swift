import Foundation
import libzstd

enum ZstandardCompression {
    /// One frame that doesn't say how long its content is, as a frame written while reading doesn't.
    static func compress(_ data: Data) -> Data {
        let context = ZSTD_createCCtx()
        defer { ZSTD_freeCCtx(context) }
        ZSTD_CCtx_setParameter(context, ZSTD_c_contentSizeFlag, 0)
        ZSTD_CCtx_setParameter(context, ZSTD_c_checksumFlag, 1)
        var compressed = Data(count: ZSTD_compressBound(data.count))
        let byteCount = compressed.withUnsafeMutableBytes { output in
            data.withUnsafeBytes { input in
                ZSTD_compress2(context, output.baseAddress, output.count, input.baseAddress, input.count)
            }
        }
        precondition(ZSTD_isError(byteCount) == 0)
        return compressed.prefix(byteCount)
    }
}
