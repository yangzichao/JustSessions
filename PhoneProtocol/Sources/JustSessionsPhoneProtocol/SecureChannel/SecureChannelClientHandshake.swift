import CryptoKit
import Foundation

public struct SecureChannelClientHandshake: Sendable {
    private let macPublicKey: Curve25519.KeyAgreement.PublicKey
    private let ephemeralKey = Curve25519.KeyAgreement.PrivateKey()
    public let hello: SecureChannelClientHello

    public init(macPublicKey macPublicKeyData: Data) throws {
        guard let macPublicKey = try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: macPublicKeyData) else {
            throw SecureChannelError.malformedKey
        }
        self.macPublicKey = macPublicKey
        hello = SecureChannelClientHello(
            version: PhoneAccessConstants.protocolVersion, ephemeralPublicKey: ephemeralKey.publicKey.rawRepresentation,
            nonce: SecureChannelKeySchedule.randomNonce())
    }

    public func finish(with serverHello: SecureChannelServerHello) throws -> SecureChannelSession {
        guard serverHello.nonce.count == SecureChannelKeySchedule.nonceByteCount else { throw SecureChannelError.malformedNonce }
        guard let serverEphemeralKey = try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: serverHello.ephemeralPublicKey) else {
            throw SecureChannelError.malformedKey
        }
        let keys = SecureChannelKeySchedule.keys(
            staticSecret: try ephemeralKey.sharedSecretFromKeyAgreement(with: macPublicKey),
            ephemeralSecret: try ephemeralKey.sharedSecretFromKeyAgreement(with: serverEphemeralKey),
            macPublicKey: macPublicKey.rawRepresentation, clientHello: hello, serverHello: serverHello)
        return SecureChannelSession(sendingKey: keys.clientToServer, receivingKey: keys.serverToClient)
    }
}
