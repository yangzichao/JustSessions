import Foundation
import JustSessionsPhoneProtocol
import Testing

struct PhonePairingLinkTests {
    private let link = PhonePairingLink(
        macName: "Zi's Mac Studio", port: 47800, addresses: ["192.168.1.20", "100.101.102.103"],
        macPublicKey: Data(repeating: 1, count: 32), code: Data(repeating: 2, count: 16))

    @Test func aLinkReadsBackFromItsURL() {
        #expect(link.url.scheme == "justsessions")
        #expect(PhonePairingLink(url: link.url) == link)
    }

    @Test func aLinkWithAShortKeyOrCodeIsRefused() throws {
        var components = try #require(URLComponents(url: link.url, resolvingAgainstBaseURL: false))
        components.queryItems = components.queryItems?.map {
            $0.name == "pk" ? URLQueryItem(name: "pk", value: Data(repeating: 1, count: 31).base64URLEncodedString) : $0
        }
        #expect(PhonePairingLink(url: try #require(components.url)) == nil)
        #expect(PhonePairingLink(url: try #require(URL(string: "https://example.com/pair"))) == nil)
    }

    @Test func base64URLRoundTripsBytesThatNeedPadding() {
        for count in 0..<8 {
            let bytes = Data((0..<count).map { UInt8(250 - $0) })
            #expect(Data(base64URLEncoded: bytes.base64URLEncodedString) == bytes)
            #expect(!bytes.base64URLEncodedString.contains("="))
        }
    }

    @Test func theBonjourRecordNamesTheMacKey() {
        let value = PhoneAccessConstants.bonjourMacKeyRecordValue(macPublicKey: link.macPublicKey)
        #expect(value == PhoneAccessConstants.bonjourMacKeyRecordValue(macPublicKey: link.macPublicKey))
        #expect(value != PhoneAccessConstants.bonjourMacKeyRecordValue(macPublicKey: Data(repeating: 3, count: 32)))
    }
}
