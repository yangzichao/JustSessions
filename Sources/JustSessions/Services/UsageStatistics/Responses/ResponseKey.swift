import CryptoKit
import Foundation

enum ResponseKey {
    private static let separator = "\u{1F}"

    static func key(_ identity: String...) -> Int64 {
        var joined = identity.joined(separator: separator)
        return joined.withUTF8 { utf8 in
            SHA256.hash(data: UnsafeRawBufferPointer(utf8)).withUnsafeBytes { $0.loadUnaligned(as: Int64.self).littleEndian }
        }
    }
}
