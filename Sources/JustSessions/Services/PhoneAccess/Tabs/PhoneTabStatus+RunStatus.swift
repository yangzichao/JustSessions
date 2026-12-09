import JustSessionsPhoneProtocol

extension PhoneTabStatus {
    init(_ runStatus: SessionRunStatus) {
        switch runStatus {
        case .running(.working): self = .working
        case .running(.needsInput): self = .waiting
        case .running(.idle), .running(nil): self = .idle
        case .finishedUnseen: self = .finishedUnseen
        case .ended: self = .ended
        case .waitingToBeShown: self = .notStarted
        }
    }
}
