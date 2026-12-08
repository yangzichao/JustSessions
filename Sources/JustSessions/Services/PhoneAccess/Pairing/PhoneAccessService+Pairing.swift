import Foundation
import JustSessionsPhoneProtocol

struct PhonePairingClaim: Sendable {
    let pending: PendingPhonePairing
    let push: PhonePushRegistration?
    let answers: AsyncStream<Bool>
}

extension PhoneAccessService {
    static let pairingAnswerTimeout: Duration = .seconds(60)
    static let maximumDeviceNameLength = 60

    func showPairingOffer() {
        pairingOffer = PhonePairingOffer.make()
    }

    func hidePairingOffer() {
        pairingOffer = nil
    }

    func pairingLink(for offer: PhonePairingOffer) -> PhonePairingLink? {
        guard let macKey else { return nil }
        return offer.link(
            macName: macName,
            port: PhoneAccessConstants.defaultPort,
            addresses: networkAddresses.map(\.address),
            macPublicKey: macKey.publicKey.rawRepresentation
        )
    }

    func claimPairingOffer(with request: PhonePairingRequest) -> PhonePairingClaim? {
        guard let offer = pairingOffer, pendingPairing == nil, offer.accepts(encodedCode: request.code, at: .now) else { return nil }
        pairingOffer = nil
        let pending = PendingPhonePairing(id: UUID(), deviceName: String(request.deviceName.prefix(Self.maximumDeviceNameLength)))
        let (answers, answerContinuation) = AsyncStream.makeStream(of: Bool.self, bufferingPolicy: .bufferingNewest(1))
        pendingPairing = pending
        pendingPairingAnswer = answerContinuation
        Task { [weak self] in
            try? await Task.sleep(for: Self.pairingAnswerTimeout)
            self?.answerPendingPairing(allowing: false, pairingID: pending.id)
        }
        return PhonePairingClaim(pending: pending, push: request.push, answers: answers)
    }

    func grant(for claim: PhonePairingClaim) async -> PhonePairingGrant? {
        var allowed = false
        for await answer in claim.answers {
            allowed = answer
            break
        }
        guard allowed else { return nil }
        let credentials = PhonePairingCredentials.make()
        let phone = credentials.pairedPhone(named: claim.pending.deviceName, pushRegistration: claim.push, at: .now)
        pairedPhones.append(phone)
        savePairedPhones()
        return PhonePairingGrant(
            deviceID: credentials.deviceID, token: credentials.token, pushKey: credentials.pushKey, welcome: welcome(for: phone))
    }

    func answerPendingPairing(allowing allowed: Bool, pairingID: UUID? = nil) {
        guard let pending = pendingPairing, pairingID == nil || pairingID == pending.id else { return }
        pendingPairing = nil
        let answer = pendingPairingAnswer
        pendingPairingAnswer = nil
        answer?.yield(allowed)
        answer?.finish()
    }
}
