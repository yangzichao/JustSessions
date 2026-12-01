import SwiftUI

struct RaisedSegmentButton: View {
    let title: LocalizedStringKey
    var count: Int?
    let isSelected: Bool
    let selectedSegmentNamespace: Namespace.ID
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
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
            .frame(maxWidth: .infinity)
            .frame(height: InterfaceScale.points(22))
            .contentShape(Rectangle())
            .background {
                if isSelected {
                    RoundedRectangle(.small)
                        .fill(ThemePalette.raisedSurface)
                        .themeShadow(.raisedSegment)
                        .matchedGeometryEffect(id: "selectedSegment", in: selectedSegmentNamespace)
                }
            }
        }
        .buttonStyle(ThemePlainButtonStyle(cornerRadius: .small))
        .accessibilityLabel(Text(title))
        .accessibilityValue(count.map { String($0) } ?? "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

extension View {
    func raisedSegmentTrack() -> some View {
        padding(2).background(ThemePalette.trackFill, in: RoundedRectangle(.control))
    }
}
