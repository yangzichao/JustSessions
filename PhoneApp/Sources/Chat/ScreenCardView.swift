import SwiftUI

struct ScreenCardView: View {
    let waitReason: String
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "bell.badge.fill")
                    .symbolRenderingMode(.hierarchical)
                Text(waitReason)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text("On screen")
                    .foregroundStyle(Color(white: 0.55))
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.orange)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            Rectangle().fill(Color(white: 0.2)).frame(height: 1)
            ScrollView(.horizontal, showsIndicators: false) {
                Text(lines.joined(separator: "\n"))
                    .font(.custom("Menlo", size: 12, relativeTo: .caption))
                    .foregroundStyle(Color(white: 0.9))
                    .lineSpacing(0)
                    .fixedSize()
                    .padding(12)
            }
        }
        .background(Color(white: 0.09), in: .rect(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.orange.opacity(0.35)))
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .combine)
    }
}
