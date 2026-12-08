import JustSessionsPhoneProtocol

enum TerminalAttachStatus: Equatable {
    case attaching
    case attached
    case unavailable(PhoneRefusal)
    case disconnected
}
