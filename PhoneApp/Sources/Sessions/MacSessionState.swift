import Foundation
import JustSessionsPhoneProtocol

struct MacSessionState: Equatable {
    enum Signal: Equatable {
        case welcomed(PhoneWelcome)
        case notTrusted
        case refused(PhoneRefusal)
    }

    private(set) var sessions: [PhoneSessionSummary] = []
    private(set) var hasReceivedSessions = false
    private(set) var transcripts: [String: [PhoneTranscriptMessage]] = [:]
    private(set) var screens: [String: [String]] = [:]
    private(set) var canType = true
    private(set) var lastKnownSessions: [String: PhoneSessionSummary] = [:]

    var waitingSessions: [PhoneSessionSummary] { sessions.filter { $0.status == .waiting } }
    var runningSessions: [PhoneSessionSummary] { sessions.filter { $0.status != .waiting } }

    func session(withID sessionID: String) -> PhoneSessionSummary? {
        sessions.first { $0.id == sessionID }
    }

    func hasEnded(sessionID: String) -> Bool {
        hasReceivedSessions && session(withID: sessionID) == nil
    }

    func lastKnownSession(withID sessionID: String) -> PhoneSessionSummary? {
        session(withID: sessionID) ?? lastKnownSessions[sessionID]
    }

    mutating func apply(_ message: PhoneServerMessage) -> Signal? {
        switch message {
        case .welcome(let welcome):
            canType = welcome.canType
            return .welcomed(welcome)
        case .paired(let grant):
            canType = grant.welcome.canType
            return nil
        case .sessions(let summaries):
            sessions = summaries
            hasReceivedSessions = true
            for summary in summaries { lastKnownSessions[summary.id] = summary }
            return nil
        case .transcript(let sessionID, let messages):
            transcripts[sessionID] = messages
            return nil
        case .screen(let sessionID, let lines):
            screens[sessionID] = lines
            return nil
        case .refused(.notTrusted):
            return .notTrusted
        case .refused(.viewOnly):
            canType = false
            return .refused(.viewOnly)
        case .refused(let refusal):
            return .refused(refusal)
        case .terminalSize:
            return nil
        }
    }

    mutating func markDisconnected() {
        hasReceivedSessions = false
    }
}
