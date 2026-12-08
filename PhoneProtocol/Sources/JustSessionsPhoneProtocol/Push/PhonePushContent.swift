import CryptoKit
import Foundation

public struct PhonePushContent: Codable, Equatable, Sendable {
    public static let maximumTitleLength = 80
    public static let maximumBodyLength = 180

    public let sessionID: String
    public let title: String
    public let body: String

    public init(sessionID: String, title: String, body: String) {
        self.sessionID = sessionID
        self.title = String(title.prefix(Self.maximumTitleLength))
        self.body = String(body.prefix(Self.maximumBodyLength))
    }

    public func sealed(with pushKey: Data) throws -> Data {
        let plaintext = try PhoneProtocolCoding.makeEncoder().encode(self)
        return try ChaChaPoly.seal(plaintext, using: SymmetricKey(data: pushKey)).combined
    }

    public init(opening sealed: Data, with pushKey: Data) throws {
        let plaintext = try ChaChaPoly.open(ChaChaPoly.SealedBox(combined: sealed), using: SymmetricKey(data: pushKey))
        self = try PhoneProtocolCoding.makeDecoder().decode(Self.self, from: plaintext)
    }
}
