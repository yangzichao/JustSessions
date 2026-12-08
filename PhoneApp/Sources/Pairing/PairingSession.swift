import Foundation
import JustSessionsPhoneProtocol

enum PairingSessionError: Error, Equatable {
    case declined
    case closedBeforeAnswer
}

enum PairingSession {
    static let approvalTimeLimit: Duration = .seconds(120)

    static func openChannel(to link: PhonePairingLink) async throws -> SecureMessageChannel {
        let candidates = link.addresses.map { ConnectionCandidate.address($0, port: link.port) }
        let macPublicKey = link.macPublicKey
        let winner = try await ConnectionRace.firstSuccess(
            among: candidates, stagger: .milliseconds(250),
            attempt: { candidate in
                try await withTimeLimit(ControlChannelOpener.attemptTimeLimit) {
                    try await SecureMessageChannel.open(endpoint: candidate.endpoint, macPublicKey: macPublicKey)
                }
            },
            discardLateWinner: { channel in channel.close() })
        return winner.value
    }

    static func requestApproval(over channel: SecureMessageChannel, request: PhonePairingRequest) async throws -> PhonePairingGrant {
        try channel.send(.pair(request))
        return try await withTimeLimit(approvalTimeLimit) {
            for try await frame in channel.frames {
                switch frame.decodedServerMessage() {
                case .paired(let grant): return grant
                case .refused(.pairingDeclined), .refused(.notTrusted): throw PairingSessionError.declined
                default: continue
                }
            }
            throw PairingSessionError.closedBeforeAnswer
        }
    }

    static func pairedMac(from grant: PhonePairingGrant, link: PhonePairingLink) -> PairedMac {
        PairedMac(
            macName: grant.welcome.macName, port: link.port, macPublicKey: link.macPublicKey, pairingAddresses: link.addresses,
            welcomeEndpoints: grant.welcome.endpoints, deviceID: grant.deviceID, token: grant.token, pushKey: grant.pushKey,
            canType: grant.welcome.canType)
    }
}
