import JustSessionsAppearance
import SwiftTerm
import UIKit

@MainActor
enum TerminalThemeStyling {
    static let minimumContrastRatio: CGFloat = 4.5

    static func apply(_ palette: TerminalPalette, to terminalView: TerminalView) {
        let scheme = palette.scheme
        terminalView.nativeForegroundColor = UIColor(hexValue: scheme.foreground)
        terminalView.nativeBackgroundColor = UIColor(hexValue: palette.background)
        terminalView.selectedTextBackgroundColor = UIColor(hexValue: scheme.selectionBackground)
        terminalView.selectedTextForegroundColor = UIColor(hexValue: scheme.readableSelectionForeground)
        terminalView.caretColor = UIColor(hexValue: scheme.foreground)
        terminalView.caretTextColor = UIColor(hexValue: palette.background)
        terminalView.getTerminal().ansi256PaletteStrategy = .xterm
        terminalView.installColors(palette.distinguishableANSIHexColors.map(SwiftTerm.Color.init(hexValue:)))
        terminalView.minimumContrastRatio = minimumContrastRatio
        terminalView.keyboardAppearance = palette.isDark ? .dark : .light
        terminalView.setNeedsDisplay()
    }
}

extension SwiftTerm.Color {
    convenience init(hexValue: UInt32) {
        self.init(
            red: UInt16((hexValue >> 16) & 0xFF) * 257,
            green: UInt16((hexValue >> 8) & 0xFF) * 257,
            blue: UInt16(hexValue & 0xFF) * 257
        )
    }
}
