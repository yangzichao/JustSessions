import CryptoKit
import Foundation

enum PhoneAccessMacKey {
    static func loadOrCreate(in directory: URL) throws -> Curve25519.KeyAgreement.PrivateKey {
        let file = directory.appendingPathComponent("mac-key")
        if let saved = try? Data(contentsOf: file), let key = try? Curve25519.KeyAgreement.PrivateKey(rawRepresentation: saved) {
            return key
        }
        let key = Curve25519.KeyAgreement.PrivateKey()
        try OwnerOnlyFile.write(key.rawRepresentation, to: file)
        return key
    }
}

enum RandomBytes {
    static func make(count: Int) -> Data {
        SymmetricKey(size: SymmetricKeySize(bitCount: count * 8)).withUnsafeBytes { Data($0) }
    }
}
