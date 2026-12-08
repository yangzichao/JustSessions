public enum PhoneClientMessage: Equatable, Sendable {
    case hello(PhoneHello)
    case pair(PhonePairingRequest)
    case followTranscript(sessionID: String?)
    case sendText(sessionID: String, text: String)
    case sendKey(sessionID: String, key: PhoneQuickKey)
    case attachTerminal(sessionID: String, size: PhoneTerminalSize)
    case resizeTerminal(PhoneTerminalSize)
    case unpair
}

extension PhoneClientMessage: Codable {
    private enum Kind: String, Codable {
        case hello, pair, followTranscript, sendText, sendKey, attachTerminal, resizeTerminal, unpair
    }

    private enum CodingKeys: String, CodingKey {
        case type, hello, pair, sessionID, text, key, size
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Kind.self, forKey: .type) {
        case .hello:
            self = .hello(try container.decode(PhoneHello.self, forKey: .hello))
        case .pair:
            self = .pair(try container.decode(PhonePairingRequest.self, forKey: .pair))
        case .followTranscript:
            self = .followTranscript(sessionID: try container.decodeIfPresent(String.self, forKey: .sessionID))
        case .sendText:
            self = .sendText(
                sessionID: try container.decode(String.self, forKey: .sessionID), text: try container.decode(String.self, forKey: .text))
        case .sendKey:
            self = .sendKey(
                sessionID: try container.decode(String.self, forKey: .sessionID),
                key: try container.decode(PhoneQuickKey.self, forKey: .key))
        case .attachTerminal:
            self = .attachTerminal(
                sessionID: try container.decode(String.self, forKey: .sessionID),
                size: try container.decode(PhoneTerminalSize.self, forKey: .size))
        case .resizeTerminal:
            self = .resizeTerminal(try container.decode(PhoneTerminalSize.self, forKey: .size))
        case .unpair:
            self = .unpair
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .hello(let hello):
            try container.encode(Kind.hello, forKey: .type)
            try container.encode(hello, forKey: .hello)
        case .pair(let request):
            try container.encode(Kind.pair, forKey: .type)
            try container.encode(request, forKey: .pair)
        case .followTranscript(let sessionID):
            try container.encode(Kind.followTranscript, forKey: .type)
            try container.encodeIfPresent(sessionID, forKey: .sessionID)
        case .sendText(let sessionID, let text):
            try container.encode(Kind.sendText, forKey: .type)
            try container.encode(sessionID, forKey: .sessionID)
            try container.encode(text, forKey: .text)
        case .sendKey(let sessionID, let key):
            try container.encode(Kind.sendKey, forKey: .type)
            try container.encode(sessionID, forKey: .sessionID)
            try container.encode(key, forKey: .key)
        case .attachTerminal(let sessionID, let size):
            try container.encode(Kind.attachTerminal, forKey: .type)
            try container.encode(sessionID, forKey: .sessionID)
            try container.encode(size, forKey: .size)
        case .resizeTerminal(let size):
            try container.encode(Kind.resizeTerminal, forKey: .type)
            try container.encode(size, forKey: .size)
        case .unpair:
            try container.encode(Kind.unpair, forKey: .type)
        }
    }
}
