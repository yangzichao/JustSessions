import SwiftUI

struct ProjectChangeLineCountsLabel: View {
    let added: Int
    let removed: Int

    var body: some View {
        HStack(spacing: 4) {
            Text(verbatim: "+\(added.formatted())")
                .foregroundStyle(ThemePalette.live)
            Text(verbatim: "−\(removed.formatted())")
                .foregroundStyle(ThemePalette.errorText)
        }
        .font(ThemeFont.detail.monospacedDigit())
        .lineLimit(1)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(added) lines added, \(removed) removed"))
    }
}
