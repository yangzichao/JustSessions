import JustSessionsPhoneProtocol
import SwiftUI

struct ChatTranscriptView: View {
    private static let bottomAnchorID = "transcript-bottom"

    let session: PhoneSessionSummary?
    let messages: [PhoneTranscriptMessage]
    let screenLines: [String]
    let hasEnded: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    if let session {
                        ChatSessionHeader(session: session, hasEnded: hasEnded)
                    }
                    if messages.isEmpty {
                        Text("No messages yet.")
                            .font(.subheadline)
                            .foregroundStyle(ThemePalette.secondaryText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                    }
                    ForEach(Array(messages.enumerated()), id: \.offset) { _, message in
                        ChatMessageView(message: message)
                    }
                    if let wait = session?.wait, session?.status == .waiting, !screenLines.isEmpty, !hasEnded {
                        ScreenCardView(waitReason: wait.reason, lines: screenLines)
                    }
                    Color.clear.frame(height: 1).id(Self.bottomAnchorID)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .modifier(TranscriptScrollAnchoring())
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.count) {
                withAnimation(.snappy) { proxy.scrollTo(Self.bottomAnchorID, anchor: .bottom) }
            }
            .onChange(of: screenLines) {
                withAnimation(.snappy) { proxy.scrollTo(Self.bottomAnchorID, anchor: .bottom) }
            }
        }
    }
}

struct ChatSessionHeader: View {
    let session: PhoneSessionSummary
    let hasEnded: Bool

    var body: some View {
        HStack(spacing: 12) {
            ProviderBadgeView(toolName: session.toolName, size: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.title)
                    .font(.headline)
                    .foregroundStyle(ThemePalette.ink)
                    .lineLimit(2)
                Text("\(session.projectName) · \(session.toolName)")
                    .font(.footnote)
                    .foregroundStyle(ThemePalette.secondaryText)
            }
            Spacer(minLength: 0)
            if hasEnded {
                Text("Ended")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ThemePalette.secondaryText)
            } else {
                SessionStatusLabel(status: session.status)
            }
        }
        .padding(.bottom, 6)
    }
}

struct ChatMessageView: View {
    let message: PhoneTranscriptMessage

    var body: some View {
        switch message.role {
        case .user:
            UserMessageBubble(text: message.text)
        case .assistant:
            AssistantMessageView(text: message.text)
        case .tool:
            ToolCallRow(text: message.text)
        }
    }
}
