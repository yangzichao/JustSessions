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
