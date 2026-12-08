import SwiftUI

struct ComposeBar: View {
    let isEnabled: Bool
    let onSend: (String) -> Bool
    @State private var draft = ""
    @State private var sentCount = 0
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("Message", text: $draft, axis: .vertical)
                .lineLimit(1...6)
                .focused($isFocused)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 20, style: .continuous))
            Button(action: send) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 34))
                    .symbolRenderingMode(.hierarchical)
            }
            .disabled(!canSend)
            .accessibilityLabel("Send")
        }
        .padding(.horizontal, 12)
        .sensoryFeedback(.success, trigger: sentCount)
    }

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSend: Bool {
        isEnabled && !trimmedDraft.isEmpty
    }

    private func send() {
        guard canSend, onSend(trimmedDraft) else { return }
        draft = ""
        sentCount += 1
    }
}
