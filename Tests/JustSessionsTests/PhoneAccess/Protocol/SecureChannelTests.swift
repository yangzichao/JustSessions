import CryptoKit
import Foundation
import JustSessionsPhoneProtocol
import Testing

struct SecureChannelTests {
    private func connectedSessions() throws -> (phone: SecureChannelSession, mac: SecureChannelSession) {
        let macKey = Curve25519.KeyAgreement.PrivateKey()
        let phoneHandshake = try SecureChannelClientHandshake(macPublicKey: macKey.publicKey.rawRepresentation)
        let (serverHello, macSession) = try SecureChannelServerHandshake.respond(to: phoneHandshake.hello, macKey: macKey)
        return (try phoneHandshake.finish(with: serverHello), macSession)
    }

    @Test func framesSealedOnOneSideOpenOnTheOtherInBothDirections() throws {
        var (phone, mac) = try connectedSessions()
        let message = SecureFrame(kind: .message, payload: Data("hello".utf8))
        #expect(try mac.open(try phone.seal(message)) == message)
        let bytes = SecureFrame(kind: .terminalBytes, payload: Data([0x1B, 0x5B, 0x41]))
        #expect(try phone.open(try mac.seal(bytes)) == bytes)
        #expect(try phone.open(try mac.seal(message)) == message)
    }

    @Test func aReplayedFrameIsRejected() throws {
        var (phone, mac) = try connectedSessions()
        let sealed = try phone.seal(SecureFrame(kind: .message, payload: Data("once".utf8)))
        _ = try mac.open(sealed)
        #expect(throws: SecureChannelError.frameRejected) { try mac.open(sealed) }
    }

    @Test func aChangedFrameIsRejected() throws {
        var (phone, mac) = try connectedSessions()
        var sealed = try phone.seal(SecureFrame(kind: .message, payload: Data("intact".utf8)))
        sealed[0] ^= 0x01
        #expect(throws: SecureChannelError.frameRejected) { try mac.open(sealed) }
    }

    @Test func aPhoneHoldingAnotherMacsKeyCannotReadTheMac() throws {
        let macKey = Curve25519.KeyAgreement.PrivateKey()
        let impostorKey = Curve25519.KeyAgreement.PrivateKey()
        let phoneHandshake = try SecureChannelClientHandshake(macPublicKey: impostorKey.publicKey.rawRepresentation)
        var (serverHello, mac) = try SecureChannelServerHandshake.respond(to: phoneHandshake.hello, macKey: macKey)
        var phone = try phoneHandshake.finish(with: serverHello)
        #expect(throws: SecureChannelError.frameRejected) { try phone.open(try mac.seal(SecureFrame(kind: .message, payload: Data()))) }
        serverHello = SecureChannelServerHello(ephemeralPublicKey: Data(count: 31), nonce: serverHello.nonce)
        #expect(throws: SecureChannelError.malformedKey) { try phoneHandshake.finish(with: serverHello) }
    }

    @Test func aHelloFromAnotherProtocolVersionIsRefused() throws {
        let macKey = Curve25519.KeyAgreement.PrivateKey()
        let hello = try SecureChannelClientHandshake(macPublicKey: macKey.publicKey.rawRepresentation).hello
        let futureHello = SecureChannelClientHello(
            version: hello.version + 1, ephemeralPublicKey: hello.ephemeralPublicKey, nonce: hello.nonce)
        #expect(throws: SecureChannelError.unsupportedVersion) { try SecureChannelServerHandshake.respond(to: futureHello, macKey: macKey) }
    }
}
