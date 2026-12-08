import CryptoKit
import Foundation

public struct SecureChannelSession: Sendable {
    private let sendingKey: SymmetricKey
    private let receivingKey: SymmetricKey
    private var sentFrameCount: UInt64 = 0
    private var receivedFrameCount: UInt64 = 0

    init(sendingKey: SymmetricKey, receivingKey: SymmetricKey) {
        self.sendingKey = sendingKey
        self.receivingKey = receivingKey
    }

    public mutating func seal(_ frame: SecureFrame) throws -> Data {
        let nonce = try Self.nonce(forFrameNumber: sentFrameCount)
        sentFrameCount += 1
        let box = try ChaChaPoly.seal(frame.plaintext, using: sendingKey, nonce: nonce)
        var sealed = Data(box.ciphertext)
        sealed.append(box.tag)
        return sealed
    }

    public mutating func open(_ sealed: Data) throws -> SecureFrame {
        guard sealed.count >= 16 else { throw SecureChannelError.frameRejected }
        let nonce = try Self.nonce(forFrameNumber: receivedFrameCount)
        do {
            let box = try ChaChaPoly.SealedBox(nonce: nonce, ciphertext: sealed.dropLast(16), tag: sealed.suffix(16))
            let plaintext = try ChaChaPoly.open(box, using: receivingKey)
            receivedFrameCount += 1
            return try SecureFrame(plaintext: plaintext)
        } catch let error as SecureChannelError {
            throw error
        } catch {
            throw SecureChannelError.frameRejected
        }
    }

    private static func nonce(forFrameNumber frameNumber: UInt64) throws -> ChaChaPoly.Nonce {
        var bytes = Data(count: 4)
        withUnsafeBytes(of: frameNumber.bigEndian) { bytes.append(contentsOf: $0) }
        return try ChaChaPoly.Nonce(data: bytes)
    }
}
