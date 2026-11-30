import SwiftUI

struct FilesPanelSearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(ThemePalette.secondaryText)
            TextField("Search file names", text: $text)
                .textFieldStyle(.plain)
                .onExitCommand { text = "" }
                .accessibilityLabel("Search the project's file names")
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(ThemePlainButtonStyle(horizontalPadding: 2, verticalPadding: 2))
                .foregroundStyle(ThemePalette.tertiaryText)
                .help("Clear search")
                .accessibilityLabel("Clear search")
            }
        }
        .font(ThemeFont.callout)
        .padding(.horizontal, 8)
        .frame(height: InterfaceScale.points(26))
        .background(ThemePalette.raisedSurface, in: RoundedRectangle(.control))
        .overlay(RoundedRectangle(.control).strokeBorder(ThemePalette.hairline))
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
    }
}
