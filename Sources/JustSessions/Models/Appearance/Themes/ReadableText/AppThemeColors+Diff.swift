import JustSessionsAppearance

extension AppThemeColors {
    static func diffColors(contentSurface: UInt32, secondaryText: UInt32, isDark: Bool) -> DiffHexColors {
        func tinted(by tint: AdaptiveHexColor, fraction: Double) -> UInt32 {
            ThemeColorContrast.blend(contentSurface, with: tint.value(isDark: isDark), fraction: fraction)
        }
        let hunkLineSurface = tinted(by: DiffLineHexColors.hunk, fraction: 0.08)
        return DiffHexColors(
            addedLineSurface: tinted(by: DiffLineHexColors.added, fraction: 0.16),
            removedLineSurface: tinted(by: DiffLineHexColors.removed, fraction: 0.16),
            hunkLineSurface: hunkLineSurface,
            hunkText: ThemeColorContrast.readableText(secondaryText, on: [hunkLineSurface])
        )
    }
}
