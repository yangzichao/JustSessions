import Foundation

final class CodexRolloutStream {
    private enum Source {
        case plain(FileHandle)
        case compressed(ZstandardStreamDecoder)
    }

    private let source: Source

    init?(file: URL) {
        let file = CodexRolloutFile.current(for: file)
        guard let handle = RegularFileOpening.open(file) else { return nil }
        if CodexRolloutFile.isCompressed(file) {
            guard let decoder = try? ZstandardStreamDecoder(decoding: handle) else { return nil }
            source = .compressed(decoder)
        } else {
            source = .plain(handle)
        }
    }

    func read(upToCount byteCount: Int) throws -> Data {
        switch source {
        case .plain(let handle): try handle.read(upToCount: byteCount) ?? Data()
        case .compressed(let decoder): try decoder.read(upToCount: byteCount)
        }
    }

    static func start(of file: URL, maximumByteCount: Int) -> Data? {
        try? CodexRolloutStream(file: file)?.read(upToCount: maximumByteCount)
    }
}
