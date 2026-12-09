public struct PhoneTab: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let title: String
    public let toolName: String?
    public let sessionID: String?
    public let status: PhoneTabStatus

    public init(id: String, title: String, toolName: String?, sessionID: String?, status: PhoneTabStatus) {
        self.id = id
        self.title = title
        self.toolName = toolName
        self.sessionID = sessionID
        self.status = status
    }
}

public enum PhoneTabStatus: String, Codable, Sendable {
    case working
    case waiting
    case idle
    case finishedUnseen
    case ended
    case notStarted
}
