import CryptoKit
import Foundation

public enum SecureChannelServerHandshake {
    public static func respond(
        to clientHello: SecureChannelClientHello, macKey: Curve25519.KeyAgreement.PrivateKey
    ) throws -> (hello: SecureChannelServerHello, session: SecureChannelSession) {
        guard clientHello.version == PhoneAccessConstants.protocolVersion else { throw SecureChannelError.unsupportedVersion }
        guard clientHello.nonce.count == SecureChannelKeySchedule.nonceByteCount else { throw SecureChannelError.malformedNonce }
        guard let clientEphemeralKey = try? Curve25519.KeyAgreement.PublicKey(rawRepresentation: clientHello.ephemeralPublicKey) else {
            throw SecureChannelError.malformedKey
        }
        let ephemeralKey = Curve25519.KeyAgreement.PrivateKey()
        let serverHello = SecureChannelServerHello(
            ephemeralPublicKey: ephemeralKey.publicKey.rawRepresentation, nonce: SecureChannelKeySchedule.randomNonce())
        let keys = SecureChannelKeySchedule.keys(
            staticSecret: try macKey.sharedSecretFromKeyAgreement(with: clientEphemeralKey),
            ephemeralSecret: try ephemeralKey.sharedSecretFromKeyAgreement(with: clientEphemeralKey),
            macPublicKey: macKey.publicKey.rawRepresentation, clientHello: clientHello, serverHello: serverHello)
        return (serverHello, SecureChannelSession(sendingKey: keys.serverToClient, receivingKey: keys.clientToServer))
    }
}
