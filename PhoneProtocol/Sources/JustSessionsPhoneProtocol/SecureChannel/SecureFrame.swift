import Foundation

public struct SecureFrame: Equatable, Sendable {
    public enum Kind: UInt8, Sendable {
        case message = 1
        case terminalBytes = 2
    }

    public let kind: Kind
    public let payload: Data

    public init(kind: Kind, payload: Data) {
        self.kind = kind
        self.payload = payload
    }

    var plaintext: Data {
        var bytes = Data([kind.rawValue])
        bytes.append(payload)
        return bytes
    }

    init(plaintext: Data) throws {
        guard let first = plaintext.first else { throw SecureChannelError.emptyFrame }
        guard let kind = Kind(rawValue: first) else { throw SecureChannelError.unknownFrameKind }
        self.init(kind: kind, payload: Data(plaintext.dropFirst()))
    }
}
