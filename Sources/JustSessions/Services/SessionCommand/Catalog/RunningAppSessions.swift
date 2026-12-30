import Foundation

struct RunningAppSessions: Sendable, Equatable {
    let tmuxSessionNames: Set<String>?
    var currentTmuxSessionName: String?
    var currentSessionIDs: Set<String> = []

    static let none = RunningAppSessions(tmuxSessionNames: [])

    static func onThisMac(environment: [String: String] = ProcessInfo.processInfo.environment) -> RunningAppSessions {
        let resolver = NativeCLICommandResolver(
            searchDirectories: LoginShellEnvironment.parsePathDirectories(environment["PATH"] ?? ""), inheritedEnvironment: environment)
        let currentSessionIDs = AskingAgentEnvironment.sessionIDs(in: environment)
        let server = resolver.probeThisMacTmuxServer()
        let paneProcessIDs = server?.appSessionPaneProcessIDs() ?? [:]
        guard !paneProcessIDs.isEmpty || server?.answersCommands == true else {
            return RunningAppSessions(tmuxSessionNames: nil, currentSessionIDs: currentSessionIDs)
        }
        return RunningAppSessions(
            paneProcessIDs: paneProcessIDs, ancestorProcessIDs: RunningProcessInfo.ancestors(of: getpid()),
            currentSessionIDs: currentSessionIDs)
    }

    init(tmuxSessionNames: Set<String>?, currentTmuxSessionName: String? = nil, currentSessionIDs: Set<String> = []) {
        self.tmuxSessionNames = tmuxSessionNames
        self.currentTmuxSessionName = currentTmuxSessionName
        self.currentSessionIDs = currentSessionIDs
    }

    init(paneProcessIDs: [String: Int32], ancestorProcessIDs: [Int32], currentSessionIDs: Set<String> = []) {
        self.init(
            tmuxSessionNames: Set(paneProcessIDs.keys),
            currentTmuxSessionName: paneProcessIDs.first { ancestorProcessIDs.contains($0.value) }?.key,
            currentSessionIDs: currentSessionIDs)
    }

    func isRunning(_ conversation: Conversation) -> Bool? {
        guard conversation.host == .thisMac else { return nil }
        return tmuxSessionNames?.contains(TmuxSessionName.forConversation(conversation))
    }

    func isCurrent(_ conversation: Conversation) -> Bool {
        conversation.host == .thisMac
            && (currentTmuxSessionName == TmuxSessionName.forConversation(conversation)
                || currentSessionIDs.contains(conversation.sessionID))
    }
}
