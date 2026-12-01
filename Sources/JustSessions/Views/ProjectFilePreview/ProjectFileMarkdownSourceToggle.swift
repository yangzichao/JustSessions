import SwiftUI

struct ProjectFileMarkdownSourceToggle: View {
    @Binding var showsSource: Bool

    private var label: LocalizedStringKey {
        showsSource ? "Show rendered Markdown" : "Show Markdown source"
    }

    var body: some View {
        Button {
            showsSource.toggle()
        } label: {
            Image(systemName: "chevron.left.forwardslash.chevron.right")
                .font(ThemeFont.glyph(.control))
                .foregroundStyle(showsSource ? AnyShapeStyle(ThemePalette.ink) : AnyShapeStyle(ThemePalette.secondaryText))
                .frame(width: InterfaceScale.points(24), height: InterfaceScale.points(24))
                .contentShape(Rectangle())
        }
        .buttonStyle(ThemePlainButtonStyle())
        .help(label)
        .accessibilityLabel(label)
        .accessibilityIdentifier("filePreview.markdownSourceToggle")
    }
}
