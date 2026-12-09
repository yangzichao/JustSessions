import JustSessionsAppearance
import Testing
import UIKit

@testable import JustSessions

struct PhoneThemeTests {
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func accentColorIsTheThemesInk(style: UIUserInterfaceStyle) throws {
        let accentColor = try #require(UIColor(named: "AccentColor"))
        let resolved = accentColor.resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        #expect(Self.hexValue(of: resolved) == PhoneTheme.colors(isDark: style == .dark).ink)
    }

    @Test(arguments: [false, true])
    func themeColorsResolveFromTheJustSessionsTheme(isDark: Bool) {
        let colors = ThemeInterfaceColors(seeds: isDark ? .justSessionsDark : .justSessionsLight)
        #expect(ThemePalette.contentSurface.hexValue(isDark: isDark) == colors.contentSurface)
        #expect(ThemePalette.secondaryText.hexValue(isDark: isDark) == colors.secondaryText)
        #expect(ThemeColor(role: .providerText(.codex)).hexValue(isDark: isDark) == colors.providerTextHexColors[.codex])
        #expect(ThemeColor(role: .selectedRow(.claude)).hexValue(isDark: isDark) == colors.selectedRowSurfaces[.claude])
    }

    @Test func aToolTheMacDoesNotKnowGetsAMonogramOnAnInkWash() {
        #expect(ProviderBrand(rawValue: "Gemini CLI") == nil)
        #expect(ProviderBadgeMonogram.text(for: "Gemini CLI") == "Ge")
        #expect(ThemeColor(role: .providerText(nil)).hexValue(isDark: false) == PhoneTheme.light.ink)
        #expect(ThemeColor(role: .selectedRow(nil)).hexValue(isDark: false) == PhoneTheme.light.selectedRowSurfaces[nil])
    }

    private static func hexValue(of color: UIColor) -> UInt32 {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return [red, green, blue].reduce(0) { result, component in result << 8 | UInt32((component * 255).rounded()) }
    }
}
