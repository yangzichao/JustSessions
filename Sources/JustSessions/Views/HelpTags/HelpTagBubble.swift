import SwiftUI

struct HelpTagBubble: View {
    let text: Text

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: ThemeCornerRadius.small.rawValue, style: .continuous)
    }

    var body: some View {
        text
            .font(ThemeFont.detail)
            .foregroundStyle(ThemePalette.ink)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background {
                shape
                    .fill(ThemePalette.raisedSurface)
                    .themeShadow(.floating)
            }
            .overlay { shape.strokeBorder(ThemePalette.hairline) }
    }
}
