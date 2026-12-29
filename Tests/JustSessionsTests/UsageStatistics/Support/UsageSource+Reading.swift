import Foundation

@testable import JustSessions

extension UsageSource {
    static func fixture(
        _ format: Format, file: URL, sessionID: String = "session", provider: ConversationProvider = .claude,
        version: UsageSourceVersion = UsageSourceVersion(byteCount: 1, modifiedAt: 1), parentID: String? = nil,
        projectPath: String? = "/tmp/project", createdAt: Date = .distantPast
    ) -> UsageSource {
        UsageSource(
            key: sessionID,
            session: UsageSession(
                provider: provider, host: .thisMac, conversationID: sessionID, parentConversationID: parentID, projectPath: projectPath),
            sessionID: sessionID, format: format, file: file, version: version, createdAt: createdAt)
    }

    func read(from position: UsageReadPosition? = nil) throws -> UsageReading {
        try UsageSourceReader.read(self, from: position)
    }
}

extension UsageReading {
    var offset: Int64? {
        guard case .log(let position) = position else { return nil }
        return position.byteOffset
    }
}
