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
                    .foregroundStyle(ThemePalette.secondaryText)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(ThemePalette.warningText)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            Rectangle().fill(ThemePalette.hairline).frame(height: 1)
            ScrollView(.horizontal, showsIndicators: false) {
                Text(lines.joined(separator: "\n"))
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(ThemePalette.terminalForeground)
                    .lineSpacing(0)
                    .fixedSize()
                    .padding(12)
            }
        }
        .background(ThemePalette.raisedSurface, in: RoundedRectangle(.panel))
        .overlay(RoundedRectangle(.panel).strokeBorder(ThemePalette.warning.opacity(0.45), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}
