import Foundation

@testable import JustSessions

extension Conversation {
    func onHost(_ host: SessionHost) -> Conversation {
        Conversation(
            provider: provider,
            sessionID: sessionID,
            projectPath: projectPath,
            suggestedTitle: suggestedTitle,
            updatedAt: updatedAt,
            sourceFile: sourceFile,
            host: host,
            parentSessionID: parentSessionID,
            model: model
        )
    }
}
