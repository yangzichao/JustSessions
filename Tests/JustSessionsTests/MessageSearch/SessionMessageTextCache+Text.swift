@testable import JustSessions

extension SessionMessageTextCache {
    func text(for conversationID: String, fingerprint: SessionMessageTextFingerprint) -> SessionMessageText? {
        guard case .current(let searchable) = lookup(for: conversationID, fingerprint: fingerprint) else { return nil }
        return searchable.text
    }

    func save(
        _ text: SessionMessageText, resumeState: SessionMessageTextResumeState? = nil, for conversationID: String,
        fingerprint: SessionMessageTextFingerprint
    ) {
        save(SearchableSessionText(text), resumeState: resumeState, for: conversationID, fingerprint: fingerprint)
    }
}
