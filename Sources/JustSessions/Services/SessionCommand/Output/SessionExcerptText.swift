struct SessionExcerptText {
    let session: CatalogedSession
    let excerpt: SessionExcerpt

    var text: String {
        ([SessionLines(showsProject: true).line(for: session)]
            + (excerpt.hasEarlier ? ["… earlier messages left out"] : [])
            + excerpt.entries.map(text)
            + (excerpt.hasLater ? ["… later messages left out"] : []))
            .joined(separator: "\n\n")
    }

    private func text(of entry: TranscriptEntry) -> String {
        let message = SessionMessageRecord(entry)
        let speaker =
            switch message.from {
            case .user: "User"
            case .cli: session.conversation.provider.rawValue
            case .tools: "Tool calls"
            case .note: "Note"
            }
        let time = entry.timestamp.map { [SessionCommandTime.text($0)] } ?? []
        let heading = (["[\(speaker)"] + time + ["message \(entry.id)]"]).joined(separator: " · ")
        return heading + "\n" + (message.toolCalls?.joined(separator: "\n") ?? message.text ?? "")
    }
}
