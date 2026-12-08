import SwiftUI

struct UserMessageBubble: View {
    let text: String

    var body: some View {
        HStack {
            Spacer(minLength: 48)
            Text(text)
                .font(.body)
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.accentColor.gradient, in: .rect(cornerRadius: 18, style: .continuous))
                .textSelection(.enabled)
        }
    }
}
