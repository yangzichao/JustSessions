import Foundation

public struct SecureChannelClientHello: Codable, Equatable, Sendable {
    public let version: Int
    public let ephemeralPublicKey: Data
    public let nonce: Data

    public init(version: Int, ephemeralPublicKey: Data, nonce: Data) {
        self.version = version
        self.ephemeralPublicKey = ephemeralPublicKey
        self.nonce = nonce
    }
}

public struct SecureChannelServerHello: Codable, Equatable, Sendable {
    public let ephemeralPublicKey: Data
    public let nonce: Data

    public init(ephemeralPublicKey: Data, nonce: Data) {
        self.ephemeralPublicKey = ephemeralPublicKey
        self.nonce = nonce
    }
}
