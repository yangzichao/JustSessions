import zlib

struct LastBytes {
    private static let capacity = 4_096

    private var bytes: [UInt8] = []

    var count: Int { bytes.count }
    var checksum: UInt32 {
        bytes.withUnsafeBytes { UInt32(crc32_z(0, $0.bindMemory(to: Bytef.self).baseAddress, $0.count)) }
    }

    mutating func append(_ added: UnsafeRawBufferPointer) {
        bytes.append(contentsOf: added.suffix(Self.capacity))
        bytes.removeFirst(max(0, bytes.count - Self.capacity))
    }
}
