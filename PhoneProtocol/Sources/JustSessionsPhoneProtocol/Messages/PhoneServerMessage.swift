public enum PhoneServerMessage: Equatable, Sendable {
    case welcome(PhoneWelcome)
    case paired(PhonePairingGrant)
    case sessions([PhoneSessionSummary], tabs: PhoneTabLayout?)
    case transcript(sessionID: String, messages: [PhoneTranscriptMessage])
    case screen(sessionID: String, lines: [String])
    case refused(PhoneRefusal)
    case terminalSize(PhoneTerminalSize)
}

extension PhoneServerMessage: Codable {
    private enum Kind: String, Codable {
        case welcome, paired, sessions, transcript, screen, refused, terminalSize
    }

    private enum CodingKeys: String, CodingKey {
        case type, welcome, grant, sessions, tabs, sessionID, messages, lines, reason, size
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Kind.self, forKey: .type) {
        case .welcome:
            self = .welcome(try container.decode(PhoneWelcome.self, forKey: .welcome))
        case .paired:
            self = .paired(try container.decode(PhonePairingGrant.self, forKey: .grant))
        case .sessions:
            self = .sessions(
                try container.decode([PhoneSessionSummary].self, forKey: .sessions),
                tabs: try? container.decodeIfPresent(PhoneTabLayout.self, forKey: .tabs)
            )
        case .transcript:
            self = .transcript(
                sessionID: try container.decode(String.self, forKey: .sessionID),
                messages: try container.decode([PhoneTranscriptMessage].self, forKey: .messages))
        case .screen:
            self = .screen(
                sessionID: try container.decode(String.self, forKey: .sessionID), lines: try container.decode([String].self, forKey: .lines)
            )
        case .refused:
            self = .refused(try container.decode(PhoneRefusal.self, forKey: .reason))
        case .terminalSize:
            self = .terminalSize(try container.decode(PhoneTerminalSize.self, forKey: .size))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .welcome(let welcome):
            try container.encode(Kind.welcome, forKey: .type)
            try container.encode(welcome, forKey: .welcome)
        case .paired(let grant):
            try container.encode(Kind.paired, forKey: .type)
            try container.encode(grant, forKey: .grant)
        case .sessions(let sessions, let tabs):
            try container.encode(Kind.sessions, forKey: .type)
            try container.encode(sessions, forKey: .sessions)
            try container.encodeIfPresent(tabs, forKey: .tabs)
        case .transcript(let sessionID, let messages):
            try container.encode(Kind.transcript, forKey: .type)
            try container.encode(sessionID, forKey: .sessionID)
            try container.encode(messages, forKey: .messages)
        case .screen(let sessionID, let lines):
            try container.encode(Kind.screen, forKey: .type)
            try container.encode(sessionID, forKey: .sessionID)
            try container.encode(lines, forKey: .lines)
        case .refused(let reason):
            try container.encode(Kind.refused, forKey: .type)
            try container.encode(reason, forKey: .reason)
        case .terminalSize(let size):
            try container.encode(Kind.terminalSize, forKey: .type)
            try container.encode(size, forKey: .size)
        }
    }
}
