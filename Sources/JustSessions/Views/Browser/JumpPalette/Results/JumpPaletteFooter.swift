import SwiftUI

struct JumpPaletteFooter: View {
    let highlightedItem: JumpPaletteItem?

    var body: some View {
        HStack(spacing: 14) {
            switch highlightedItem?.target {
            case .tab:
                hint(key: "↩", action: "Show tab")
            case .conversation:
                hint(key: "↩", action: "Show session")
                hint(key: "⌘↩", action: "Resume")
            case .project:
                hint(key: "↩", action: "New session in this project")
            case nil:
                EmptyView()
            }
            Spacer(minLength: 0)
        }
        .font(ThemeFont.detail)
        .foregroundStyle(ThemePalette.secondaryText)
        .padding(.horizontal, 14)
        .frame(height: InterfaceScale.points(28))
    }

    private func hint(key: String, action: LocalizedStringKey) -> some View {
        HStack(spacing: 4) {
            Text(verbatim: key)
            Text(action)
        }
        .accessibilityElement(children: .combine)
    }
}
