import Foundation
import JustSessionsPhoneProtocol

enum PhoneTranscriptReader {
    static let maximumMessageCount = 200
    static let maximumMessageLength = 6_000

    static func makeSource(for conversation: Conversation) -> TranscriptPageSource {
        TranscriptPageSource(
            file: conversation.sourceFile,
            provider: conversation.provider,
            sessionID: conversation.sessionID,
            isSubagentTranscript: conversation.isSubagent,
            limits: TranscriptPageLimits(targetEntryCount: maximumMessageCount, maximumRecordCount: 1_024, targetByteCount: 2 << 20),
            decodesImages: false
        )
    }

    static func latestMessages(from source: TranscriptPageSource) async -> [PhoneTranscriptMessage]? {
        guard let page = try? await source.read(.latest, refreshIndex: true, preparesMarkdown: false) else { return nil }
        return messages(in: page.entries)
    }

    static func messages(in entries: [TranscriptEntry]) -> [PhoneTranscriptMessage] {
        let messages = entries.compactMap { entry -> PhoneTranscriptMessage? in
            switch entry.content {
            case .userMessage(let text): message(.user, text)
            case .assistantMessage(let text): message(.assistant, text)
            case .toolCalls(let summaries): message(.tool, summaries.joined(separator: "\n"))
            case .note, .userImage, .toolResultImage: nil
            }
        }
        return Array(messages.suffix(maximumMessageCount))
    }

    private static func message(_ role: PhoneTranscriptMessage.Role, _ text: String) -> PhoneTranscriptMessage? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return PhoneTranscriptMessage(role: role, text: String(trimmed.prefix(maximumMessageLength)))
    }
}
