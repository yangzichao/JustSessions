import Foundation
import JustSessionsPhoneProtocol

struct PhonePairingOffer: Equatable, Sendable {
    static let lifetime: TimeInterval = 5 * 60

    let code: Data
    let expiresAt: Date

    static func make(now: Date = .now) -> PhonePairingOffer {
        PhonePairingOffer(code: RandomBytes.make(count: 16), expiresAt: now.addingTimeInterval(lifetime))
    }

    func isExpired(at now: Date) -> Bool {
        now >= expiresAt
    }

    func accepts(encodedCode: String, at now: Date) -> Bool {
        !isExpired(at: now) && Data(base64URLEncoded: encodedCode) == code
    }

    func link(macName: String, port: UInt16, addresses: [String], macPublicKey: Data) -> PhonePairingLink {
        PhonePairingLink(macName: macName, port: port, addresses: addresses, macPublicKey: macPublicKey, code: code)
    }
}

struct PendingPhonePairing: Equatable, Identifiable, Sendable {
    let id: UUID
    let deviceName: String
}
