import CryptoKit
import Foundation
import JustSessionsPhoneProtocol

struct PairedPhone: Codable, Equatable, Identifiable, Sendable {
    let id: String
    var name: String
    let tokenDigest: Data
    let pushKey: Data
    var canType: Bool
    let pairedAt: Date
    var lastConnectedAt: Date?
    var pushRegistration: PhonePushRegistration?

    static func digest(ofToken token: String) -> Data {
        Data(SHA256.hash(data: Data(token.utf8)))
    }

    func accepts(token: String) -> Bool {
        let presented = Self.digest(ofToken: token)
        guard presented.count == tokenDigest.count else { return false }
        return zip(presented, tokenDigest).reduce(UInt8(0)) { $0 | ($1.0 ^ $1.1) } == 0
    }
}

struct PhonePairingCredentials: Sendable {
    let deviceID: String
    let token: String
    let pushKey: Data

    static func make() -> PhonePairingCredentials {
        PhonePairingCredentials(
            deviceID: UUID().uuidString,
            token: RandomBytes.make(count: 32).base64URLEncodedString,
            pushKey: RandomBytes.make(count: 32)
        )
    }

    func pairedPhone(named name: String, pushRegistration: PhonePushRegistration?, at now: Date) -> PairedPhone {
        PairedPhone(
            id: deviceID,
            name: name,
            tokenDigest: PairedPhone.digest(ofToken: token),
            pushKey: pushKey,
            canType: true,
            pairedAt: now,
            lastConnectedAt: now,
            pushRegistration: pushRegistration
        )
    }
}
