import JustSessionsAppearance

enum PhoneTheme {
    static let light = ThemeInterfaceColors(seeds: .justSessionsLight)
    static let dark = ThemeInterfaceColors(seeds: .justSessionsDark)

    static func colors(isDark: Bool) -> ThemeInterfaceColors {
        isDark ? dark : light
    }
}
