import Foundation
import JustSessionsPhoneProtocol

enum PairingStep: Equatable {
    case instructions
    case scanning
    case confirming(PhonePairingLink)
    case connecting(macName: String)
    case waitingForApproval(macName: String)
    case paired(macName: String)
    case failed(PairingFailure)
}

enum PairingFailure: Equatable {
    case unreadableCode
    case unreachable(macName: String)
    case declined(macName: String)
    case timedOut(macName: String)
    case connectionLost(macName: String)
    case couldNotSave
}
