import JustSessionsPhoneProtocol
import SwiftUI

enum MacTabAvailability: Equatable {
    case openable(sessionID: String)
    case onSSHHost(String)
    case plainTerminal
    case notStarted
    case ended
    case notOpenable

    init(tab: PhoneTab, group: PhoneTabGroup, listedSessionIDs: Set<String>) {
        if let sessionID = tab.sessionID, listedSessionIDs.contains(sessionID) {
            self = .openable(sessionID: sessionID)
        } else if let destination = group.sshDestination {
            self = .onSSHHost(destination)
        } else if tab.toolName == nil {
            self = .plainTerminal
        } else if tab.status == .notStarted {
            self = .notStarted
        } else if tab.status == .ended {
            self = .ended
        } else {
            self = .notOpenable
        }
    }

    var sessionID: String? {
        guard case .openable(let sessionID) = self else { return nil }
        return sessionID
    }

    var shortReason: Text? {
        switch self {
        case .openable: nil
        case .onSSHHost(let destination): Text("On \(destination) · open on the Mac")
        case .plainTerminal: Text("Terminal · open on the Mac")
        case .notStarted: Text("Not started · open on the Mac")
        case .ended: Text("Ended")
        case .notOpenable: Text("Open on the Mac")
        }
    }

    var explanation: Text? {
        switch self {
        case .openable: nil
        case .onSSHHost(let destination):
            Text("This tab runs on \(destination) over SSH. The phone opens sessions on the Mac itself, so open this one on the Mac.")
        case .plainTerminal: Text("This is a plain terminal tab. The phone opens CLI sessions only, so open this one on the Mac.")
        case .notStarted: Text("This tab's CLI starts when you show the tab on the Mac.")
        case .ended: Text("This tab's CLI has ended, so there is nothing to open.")
        case .notOpenable: Text("The phone can't open this tab. Open it on the Mac.")
        }
    }
}
