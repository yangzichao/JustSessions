@testable import JustSessions

@MainActor
final class HeldOutlineReads {
    private var releasedSessions: Set<String> = []
    private var heldReads: [String: [CheckedContinuation<Void, Never>]] = [:]

    func read(with reader: ConversationOutlineReader) async throws -> ConversationOutline? {
        await waitForRelease(of: reader.conversation.transcriptKey)
        try Task.checkCancellation()
        return try await reader.update()
    }

    func release(_ conversation: Conversation) {
        releasedSessions.insert(conversation.transcriptKey)
        for read in heldReads.removeValue(forKey: conversation.transcriptKey) ?? [] { read.resume() }
    }

    private func waitForRelease(of session: String) async {
        guard !releasedSessions.contains(session) else { return }
        await withCheckedContinuation { heldReads[session, default: []].append($0) }
    }
}
