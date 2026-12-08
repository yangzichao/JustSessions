import Foundation

public struct PhoneSessionSummary: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let toolName: String
    public let title: String
    public let projectName: String
    public let status: PhoneSessionStatus
    public let wait: PhoneSessionWait?

    public init(id: String, toolName: String, title: String, projectName: String, status: PhoneSessionStatus, wait: PhoneSessionWait?) {
        self.id = id
        self.toolName = toolName
        self.title = title
        self.projectName = projectName
        self.status = status
        self.wait = wait
    }
}

public enum PhoneSessionStatus: String, Codable, Sendable {
    case working
    case idle
    case waiting
}

public struct PhoneSessionWait: Codable, Equatable, Sendable {
    public let reason: String
    public let since: Date

    public init(reason: String, since: Date) {
        self.reason = reason
        self.since = since
    }
}
