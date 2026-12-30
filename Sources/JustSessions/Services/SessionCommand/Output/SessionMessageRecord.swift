import Foundation

struct SessionMessageRecord: Encodable, Equatable {
    enum Speaker: String, Encodable {
        case user
        case cli
        case tools
        case note
    }

    let message: Int
    let from: Speaker
    let time: Date?
    let text: String?
    let toolCalls: [String]?

    init(_ entry: TranscriptEntry) {
        message = entry.id
        time = entry.timestamp
        switch entry.content {
        case .userMessage(let text): (from, self.text, toolCalls) = (.user, text, nil)
        case .assistantMessage(let text): (from, self.text, toolCalls) = (.cli, text, nil)
        case .toolCalls(let calls): (from, text, toolCalls) = (.tools, nil, calls)
        case .note(let text): (from, self.text, toolCalls) = (.note, text, nil)
        case .userImage: (from, text, toolCalls) = (.user, "[image]", nil)
        case .toolResultImage: (from, text, toolCalls) = (.tools, "[image]", nil)
        }
    }
}

struct SessionExcerptDocument: Encodable {
    let note = SessionCommandJSON.sessionTextNote
    let session: SessionRecord
    let messages: [SessionMessageRecord]
    let hasEarlierMessages: Bool
    let hasLaterMessages: Bool

    init(session: SessionRecord, excerpt: SessionExcerpt) {
        self.session = session
        messages = excerpt.entries.map(SessionMessageRecord.init)
        hasEarlierMessages = excerpt.hasEarlier
        hasLaterMessages = excerpt.hasLater
    }
}
