import SwiftUI

struct FilesPanelDropAreaMark: View {
    let frame: CGRect

    private static let outlineWidth: CGFloat = 2

    var body: some View {
        ZStack {
            RoundedRectangle(.card)
                .fill(ThemePalette.pressedFill)
            RoundedRectangle(.card)
                .strokeBorder(ThemePalette.ink, lineWidth: Self.outlineWidth)
        }
        .padding(4)
        .frame(width: frame.width, height: frame.height)
        .offset(x: frame.minX, y: frame.minY)
        .transition(.opacity)
    }
}
