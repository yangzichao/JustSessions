import Foundation
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

struct PairingStorageTests {
    @Test func grantAndLinkBecomeAPairedMac() {
        let link = PhonePairingLink(
            macName: "Studio", port: 47800, addresses: ["192.168.1.20", "100.101.102.103"], macPublicKey: Data(repeating: 7, count: 32),
            code: Data(repeating: 1, count: 16))
        let grant = PhonePairingGrant(
            deviceID: "device-1", token: "token-1", pushKey: Data(repeating: 9, count: 32),
            welcome: PhoneWelcome(macName: "Studio Mac", canType: true, endpoints: ["192.168.1.21"]))
        let pairedMac = PairingSession.pairedMac(from: grant, link: link)
        #expect(pairedMac.macName == "Studio Mac")
        #expect(pairedMac.knownAddresses == ["192.168.1.21", "192.168.1.20", "100.101.102.103"])
        #expect(pairedMac.pushKey == Data(repeating: 9, count: 32))
    }

    @Test func knownAddressesDropDuplicates() {
        let pairedMac = PairedMac(
            macName: "Studio", port: 47800, macPublicKey: Data(count: 32), pairingAddresses: ["10.0.0.2", "100.64.0.9"],
            welcomeEndpoints: ["100.64.0.9", "10.0.0.3"], deviceID: "d", token: "t", pushKey: Data(count: 32), canType: true)
        #expect(pairedMac.knownAddresses == ["100.64.0.9", "10.0.0.3", "10.0.0.2"])
    }

    @Test func candidatesPutBonjourFirstAndKeepAddressOrder() {
        let candidates = ConnectionCandidate.candidates(bonjourServices: [], addresses: ["192.168.1.20", "100.101.102.103"], port: 47800)
        #expect(candidates.map(\.route) == [.localNetwork, .tailscale])
    }
}

struct ConnectionCandidateURLTests {
    @Test func ipv4AndNamesBecomePlainWebSocketURLs() {
        #expect(ConnectionCandidate.address("192.168.1.20", port: 47800).webSocketURL.absoluteString == "ws://192.168.1.20:47800/")
        #expect(
            ConnectionCandidate.address("studio.tail1234.ts.net", port: 47800).webSocketURL.absoluteString
                == "ws://studio.tail1234.ts.net:47800/")
    }

    @Test func ipv6AddressesAreBracketedWithEncodedScope() {
        #expect(ConnectionCandidate.address("fe80::1%en0", port: 47800).webSocketURL.absoluteString == "ws://[fe80::1%25en0]:47800/")
    }
}
