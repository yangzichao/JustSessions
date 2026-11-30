import SwiftUI

struct SidebarContentPicker: View {
    @Binding var selection: SidebarContentMode
    let openTabCount: Int

    @Namespace private var selectedSegmentNamespace

    var body: some View {
        ViewThatFits(in: .horizontal) {
            segments(showingTitles: true)
            segments(showingTitles: false)
        }
        .padding(2)
        .background(ThemePalette.trackFill, in: RoundedRectangle(.control))
    }

    private func segments(showingTitles: Bool) -> some View {
        SegmentsSharingSpareWidthLayout(spacing: 2) {
            segment(.projects, title: "Projects", systemImage: "list.bullet", showingTitle: showingTitles)
            segment(
                .openTabs, title: "Open tabs", systemImage: "rectangle.on.rectangle", count: openTabCount,
                showingTitle: showingTitles)
            segment(.files, title: "Files", systemImage: "folder", showingTitle: showingTitles)
        }
    }

    private func segment(
        _ mode: SidebarContentMode, title: LocalizedStringKey, systemImage: String, count: Int? = nil, showingTitle: Bool
    ) -> some View {
        let isSelected = selection == mode
        let foreground = isSelected ? AnyShapeStyle(ThemePalette.ink) : AnyShapeStyle(ThemePalette.secondaryText)

        return Button {
            selection = mode
        } label: {
            HStack(spacing: showingTitle ? 4 : 3) {
                if showingTitle {
                    Text(title)
                        .font(ThemeFont.callout.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(foreground)
                } else {
                    Image(systemName: systemImage)
                        .font(ThemeFont.glyph(.control, weight: isSelected ? .semibold : .regular))
                        .foregroundStyle(foreground)
                }
                if let count {
                    Text(count.formatted())
                        .font(ThemeFont.detail.monospacedDigit())
                        .foregroundStyle(ThemePalette.secondaryText)
                }
            }
            .lineLimit(1)
            .padding(.horizontal, 6)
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
        .help(Text(title))
        .accessibilityLabel(Text(title))
        .accessibilityValue(count.map { String($0) } ?? "")
        .accessibilityIdentifier("sidebar.mode.\(mode.rawValue)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .onboardingTourStop(mode == .openTabs ? .openTabs : nil)
    }
}
