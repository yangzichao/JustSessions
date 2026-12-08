import CryptoKit
import Foundation

enum SecureChannelKeySchedule {
    private static let label = Data("JustSessions phone v1".utf8)
    static let nonceByteCount = 32

    struct Keys {
        let clientToServer: SymmetricKey
        let serverToClient: SymmetricKey
    }

    static func keys(
        staticSecret: SharedSecret, ephemeralSecret: SharedSecret, macPublicKey: Data, clientHello: SecureChannelClientHello,
        serverHello: SecureChannelServerHello
    ) -> Keys {
        var inputKeyMaterial = Data()
        staticSecret.withUnsafeBytes { inputKeyMaterial.append(contentsOf: $0) }
        ephemeralSecret.withUnsafeBytes { inputKeyMaterial.append(contentsOf: $0) }
        let salt = Data(SHA256.hash(data: label + clientHello.nonce + serverHello.nonce))
        let transcript =
            macPublicKey + clientHello.ephemeralPublicKey + clientHello.nonce + serverHello.ephemeralPublicKey + serverHello.nonce
        let info = label + Data("keys".utf8) + Data(SHA256.hash(data: transcript))
        let derived = HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: inputKeyMaterial), salt: salt, info: info, outputByteCount: 64)
        let bytes = derived.withUnsafeBytes { Data($0) }
        return Keys(clientToServer: SymmetricKey(data: bytes.prefix(32)), serverToClient: SymmetricKey(data: bytes.suffix(32)))
    }

    static func randomNonce() -> Data {
        SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
    }
}
