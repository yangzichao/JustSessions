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
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(ThemePalette.raisedSurface, in: RoundedRectangle(.panel))
                .overlay(RoundedRectangle(.panel).stroke(ThemePalette.hairline, lineWidth: 1))
            Button(action: send) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(canSend ? ThemePalette.inkForeground : ThemePalette.tertiaryText)
                    .frame(width: 36, height: 36)
                    .background(canSend ? ThemePalette.ink : ThemePalette.trackFill, in: .circle)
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
