import SwiftUI

struct TabCountButton: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(verbatim: count > 99 ? "99+" : "\(count)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .monospacedDigit()
                .frame(minWidth: 22, minHeight: 22)
                .padding(.horizontal, 1)
                .overlay(RoundedRectangle(.control).strokeBorder(lineWidth: 1.8))
        }
        .foregroundStyle(ThemePalette.ink)
        .accessibilityLabel(Text("Show all \(count) sessions"))
        .accessibilityIdentifier("session.tabCount")
    }
}
