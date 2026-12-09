import JustSessionsAppearance
import SwiftUI
import UIKit

struct ThemeColor: ShapeStyle {
    enum Role: Sendable {
        case sidebarSurface
        case contentSurface
        case raisedSurface
        case userMessageSurface
        case ink
        case inkForeground
        case secondaryText
        case tertiaryText
        case warningText
        case errorText
        case line
        case providerText(ProviderBrand?)
        case selectedRow(ProviderBrand?)
        case terminalForeground
        case status(AdaptiveHexColor)
        case tabGroup(Int)
    }

    let role: Role
    var opacity: Double = 1

    func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        Color(hexValue: hexValue(isDark: environment.colorScheme == .dark), opacity: opacity).resolve(in: environment)
    }

    var uiColor: UIColor {
        UIColor { traits in
            UIColor(hexValue: hexValue(isDark: traits.userInterfaceStyle == .dark), alpha: opacity)
        }
    }

    var color: Color {
        Color(uiColor: uiColor)
    }

    func opacity(_ opacity: Double) -> ThemeColor {
        ThemeColor(role: role, opacity: self.opacity * opacity)
    }

    func hexValue(isDark: Bool) -> UInt32 {
        let colors = PhoneTheme.colors(isDark: isDark)
        return switch role {
        case .sidebarSurface: colors.sidebarSurface
        case .contentSurface: colors.contentSurface
        case .raisedSurface: colors.raisedSurface
        case .userMessageSurface: colors.userMessageSurface
        case .ink: colors.ink
        case .inkForeground: colors.inkForeground
        case .secondaryText: colors.secondaryText
        case .tertiaryText: colors.tertiaryText
        case .warningText: colors.warningText
        case .errorText: colors.errorText
        case .line: colors.line
        case .providerText(let brand): brand.flatMap { colors.providerTextHexColors[$0] } ?? colors.ink
        case .selectedRow(let brand): colors.selectedRowSurfaces[brand] ?? colors.sidebarSurface
        case .terminalForeground: colors.terminal.foreground
        case .status(let hexColor): hexColor.value(isDark: isDark)
        case .tabGroup(let index): colors.tabGroupHexColors[index.wrapped(toCount: colors.tabGroupHexColors.count)]
        }
    }
}

extension Int {
    fileprivate func wrapped(toCount count: Int) -> Int {
        (self % count + count) % count
    }
}
