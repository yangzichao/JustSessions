import SwiftUI

struct UserMessageBubble: View {
    let text: String

    var body: some View {
        HStack {
            Spacer(minLength: 48)
            Text(text)
                .font(.body)
                .foregroundStyle(ThemePalette.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(ThemePalette.userMessageSurface, in: RoundedRectangle(.panel))
                .textSelection(.enabled)
        }
    }
}
