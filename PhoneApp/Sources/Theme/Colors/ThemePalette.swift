import JustSessionsAppearance
import SwiftUI

enum ThemePalette {
    static let sidebarSurface = ThemeColor(role: .sidebarSurface)
    static let contentSurface = ThemeColor(role: .contentSurface)
    static let raisedSurface = ThemeColor(role: .raisedSurface)
    static let userMessageSurface = ThemeColor(role: .userMessageSurface)

    static let ink = ThemeColor(role: .ink)
    static let inkForeground = ThemeColor(role: .inkForeground)
    static let secondaryText = ThemeColor(role: .secondaryText)
    static let tertiaryText = ThemeColor(role: .tertiaryText)
    static let warningText = ThemeColor(role: .warningText)
    static let errorText = ThemeColor(role: .errorText)
    static let terminalForeground = ThemeColor(role: .terminalForeground)

    static let hairline = ThemeColor(role: .line, opacity: ThemeFillOpacity.hairline)
    static let trackFill = ThemeColor(role: .line, opacity: ThemeFillOpacity.track)
    static let pressedFill = ThemeColor(role: .line, opacity: ThemeFillOpacity.pressed)

    static let live = ThemeColor(role: .status(StatusHexColors.live))
    static let warning = ThemeColor(role: .status(StatusHexColors.warning))
    static let unseenTurn = ThemeColor(role: .status(StatusHexColors.unseenTurn))
    static let error = ThemeColor(role: .status(StatusHexColors.error))
}
