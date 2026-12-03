import Foundation

extension ConversationStore {
    func noteProjectCLIStops(after events: [SessionAttentionEvent]) {
        let projectKeys = Set(events.compactMap { projectKey(of: $0.source) })
        guard !projectKeys.isEmpty else { return }
        latestProjectCLIStops = ProjectCLIStops(
            sequenceNumber: (latestProjectCLIStops?.sequenceNumber ?? 0) + 1, projectKeys: projectKeys)
    }

    private func projectKey(of source: SessionAttentionSource) -> String? {
        switch source {
        case .tab(let id, _): terminalSessions.first { $0.id == id }?.projectDirectoryKey
        case .detachedTmux(let conversationID): conversationIndex.conversation(withID: conversationID)?.projectDirectoryKey
        }
    }
}
