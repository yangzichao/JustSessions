import SwiftUI

struct FilesPanelTabChip: View {
    let title: LocalizedStringKey
    let systemImage: String
    var count: Int?
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(ThemeFont.glyph(.control))
                    .foregroundStyle(ThemePalette.secondaryText)
                Text(title)
                    .font(ThemeFont.callout.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? AnyShapeStyle(ThemePalette.ink) : AnyShapeStyle(ThemePalette.secondaryText))
                if let count {
                    Text(count.formatted())
                        .font(ThemeFont.detail.monospacedDigit())
                        .foregroundStyle(ThemePalette.secondaryText)
                }
            }
            .lineLimit(1)
            .padding(.horizontal, 8)
            .frame(height: FilesPanelTabStrip.chipHeight)
            .contentShape(Rectangle())
            .background(FilesPanelTabChipBackground(isSelected: isSelected, isHovering: isHovering))
        }
        .buttonStyle(ThemePlainButtonStyle(cornerRadius: .small, showsHover: false))
        .onHover { isHovering = $0 }
        .accessibilityLabel(Text(title))
        .accessibilityValue(count.map { String($0) } ?? "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
