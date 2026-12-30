import SwiftUI

struct JumpPaletteView: View {
    @Bindable var model: JumpPaletteModel
    let onResize: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(ThemeFont.glyph(.control, weight: .medium))
                    .foregroundStyle(ThemePalette.secondaryText)
                    .accessibilityHidden(true)
                JumpPaletteField(
                    model: model,
                    placeholder: AppLocalization.string(
                        "Go to a tab, session, or project", language: AppInterfaceLanguage(identifier: locale.identifier)))
            }
            .padding(.horizontal, 14)
            .frame(height: InterfaceScale.points(44))
            ThemeDivider()
            if model.results.sections.isEmpty {
                Text("No tab, session, or project matches")
                    .font(ThemeFont.callout)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .frame(maxWidth: .infinity)
                    .frame(height: InterfaceScale.points(72))
            } else {
                JumpPaletteList(model: model)
                ThemeDivider()
                JumpPaletteFooter(highlightedItem: model.highlightedItem)
            }
        }
        .foregroundStyle(ThemePalette.ink)
        .background(ThemePalette.contentSurface)
        .clipShape(RoundedRectangle(.panel))
        .overlay(RoundedRectangle(.panel).strokeBorder(ThemePalette.hairline))
        .onGeometryChange(for: CGFloat.self) {
            $0.size.height
        } action: { _ in
            onResize()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("jumpPalette")
        .onChange(of: model.highlightedTarget) {
            if let title = model.highlightedItem?.title { AccessibilityNotification.Announcement(title).post() }
        }
    }
}
