import SwiftUI

struct FilesPanelNote: View {
    let systemImage: String
    let text: Text

    init(systemImage: String, _ text: Text) {
        self.systemImage = systemImage
        self.text = text
    }

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(ThemeFont.glyph(.emptyState))
                .foregroundStyle(ThemePalette.tertiaryText)
            text
                .font(ThemeFont.callout)
                .foregroundStyle(ThemePalette.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
    }
}

struct FilesPanelNoteWithAction: View {
    let systemImage: String
    let text: Text
    let actionTitle: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            FilesPanelNote(systemImage: systemImage, text)
            Button(actionTitle, action: action)
                .buttonStyle(ThemePlainButtonStyle(horizontalPadding: 6, verticalPadding: 4))
                .font(ThemeFont.callout)
        }
        .frame(maxHeight: .infinity)
    }
}
