import Foundation
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

@MainActor
struct PhonePairingTests {
    private func makeService() throws -> (PhoneAccessService, IsolatedUserDefaults) {
        let defaults = try IsolatedUserDefaults()
        return (PhoneAccessService(defaults: defaults.userDefaults), defaults)
    }

    private func request(for offer: PhonePairingOffer) -> PhonePairingRequest {
        PhonePairingRequest(
            code: offer.code.base64URLEncodedString, deviceName: "Zi's iPhone",
            push: PhonePushRegistration(deviceToken: "push-token", environment: .sandbox))
    }

    @Test func anAllowedPhoneGetsATokenTheMacAcceptsLater() async throws {
        let (service, defaults) = try makeService()
        defer { defaults.removeSuite() }
        service.showPairingOffer()
        let offer = try #require(service.pairingOffer)
        let claim = try #require(service.claimPairingOffer(with: request(for: offer)))
        #expect(service.pendingPairing?.deviceName == "Zi's iPhone")
        #expect(service.pairingOffer == nil)
        service.answerPendingPairing(allowing: true)
        let granted = try #require(await service.grant(for: claim))
        #expect(granted.pushKey.count == 32)
        #expect(service.pairedPhones.map(\.name) == ["Zi's iPhone"])
        #expect(service.pairedPhones.first?.pushRegistration?.deviceToken == "push-token")

        let hello = PhoneHello(deviceID: granted.deviceID, token: granted.token, appVersion: "1.0", push: nil)
        #expect(service.authenticate(hello)?.id == granted.deviceID)
        let wrongToken = PhoneHello(deviceID: granted.deviceID, token: granted.token + "x", appVersion: "1.0", push: nil)
        #expect(service.authenticate(wrongToken) == nil)
    }

    @Test func aDeniedPhoneGetsNothing() async throws {
        let (service, defaults) = try makeService()
        defer { defaults.removeSuite() }
        service.showPairingOffer()
        let offer = try #require(service.pairingOffer)
        let claim = try #require(service.claimPairingOffer(with: request(for: offer)))
        service.answerPendingPairing(allowing: false)
        #expect(await service.grant(for: claim) == nil)
        #expect(service.pairedPhones.isEmpty)
    }

    @Test func anAnswerForAnotherPairingIsIgnored() async throws {
        let (service, defaults) = try makeService()
        defer { defaults.removeSuite() }
        service.showPairingOffer()
        let offer = try #require(service.pairingOffer)
        let claim = try #require(service.claimPairingOffer(with: request(for: offer)))
        service.answerPendingPairing(allowing: false, pairingID: UUID())
        #expect(service.pendingPairing == claim.pending)
        service.answerPendingPairing(allowing: false, pairingID: claim.pending.id)
        #expect(service.pendingPairing == nil)
        #expect(await service.grant(for: claim) == nil)
    }

    @Test func aWrongOrUsedCodeIsRefusedWithoutAsking() throws {
        let (service, defaults) = try makeService()
        defer { defaults.removeSuite() }
        #expect(service.claimPairingOffer(with: request(for: PhonePairingOffer.make())) == nil)
        service.showPairingOffer()
        #expect(service.claimPairingOffer(with: request(for: PhonePairingOffer.make())) == nil)
        #expect(service.pendingPairing == nil)
        let offer = try #require(service.pairingOffer)
        #expect(service.claimPairingOffer(with: request(for: offer)) != nil)
        #expect(service.claimPairingOffer(with: request(for: offer)) == nil)
    }

    @Test func anOfferExpiresAfterFiveMinutes() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let offer = PhonePairingOffer.make(now: now)
        let code = offer.code.base64URLEncodedString
        #expect(offer.accepts(encodedCode: code, at: now.addingTimeInterval(299)))
        #expect(!offer.accepts(encodedCode: code, at: now.addingTimeInterval(300)))
        #expect(PairingTimeRemaining.text(until: offer.expiresAt, now: now.addingTimeInterval(1)) == "4:59")
    }

    @Test func removingAPhoneForgetsItsToken() async throws {
        let (service, defaults) = try makeService()
        defer { defaults.removeSuite() }
        let credentials = PhonePairingCredentials.make()
        service.pairedPhones = [credentials.pairedPhone(named: "iPhone", pushRegistration: nil, at: .now)]
        let hello = PhoneHello(deviceID: credentials.deviceID, token: credentials.token, appVersion: "1.0", push: nil)
        #expect(service.authenticate(hello) != nil)
        service.setCanType(false, forPhoneWithID: credentials.deviceID)
        #expect(service.pairedPhones.first?.canType == false)
        service.removePhone(withID: credentials.deviceID)
        #expect(service.authenticate(hello) == nil)
    }
}
