struct SessionLines {
    let showsProject: Bool

    func line(for session: CatalogedSession) -> String {
        let conversation = session.conversation
        var details = [
            conversation.sessionID, conversation.provider.rawValue, SessionCommandTime.text(conversation.updatedAt),
        ]
        if showsProject { details.append(conversation.projectLocation.copyablePath) }
        if session.isCurrent { details.append("this session") } else if session.isRunning == true { details.append("running") }
        if session.isArchived { details.append("archived") }
        details.append(Self.singleLine(session.title))
        return details.joined(separator: " · ")
    }

    func lines(for session: CatalogedSession, match: SessionMessageMatch?) -> String {
        guard let match else { return line(for: session) }
        return line(for: session) + "\n    message \(match.entryID): \(match.snippet.text)"
    }

    private static func singleLine(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
