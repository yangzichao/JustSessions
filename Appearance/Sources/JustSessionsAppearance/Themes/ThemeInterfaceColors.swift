public struct ThemeInterfaceColors: Equatable, Sendable {
    public let isDark: Bool
    public let sidebarSurface: UInt32
    public let contentSurface: UInt32
    public let raisedSurface: UInt32
    public let userMessageSurface: UInt32
    public let ink: UInt32
    public let inkForeground: UInt32
    public let line: UInt32
    public let terminal: TerminalColorScheme
    public let selectedRowSurfaces: [ProviderBrand?: UInt32]
    public let textSurfaces: [UInt32]
    public let secondaryText: UInt32
    public let tertiaryText: UInt32
    public let warningText: UInt32
    public let errorText: UInt32
    public let providerTextHexColors: [ProviderBrand: UInt32]
    public let tabGroupHexColors: [UInt32]

    public init(seeds: AppThemeSeeds) {
        sidebarSurface = seeds.sidebarSurface
        contentSurface = seeds.contentSurface
        raisedSurface = seeds.raisedSurface
        userMessageSurface = seeds.userMessageSurface
        line = seeds.line
        let isDark = ThemeColorContrast.isDark(contentSurface)
        self.isDark = isDark
        let selectedRowSurfaces = Self.selectedRowSurfaces(sidebarSurface: sidebarSurface, ink: seeds.ink, isDark: isDark)
        let textSurfaces = Self.textSurfaces(
            sidebarSurface: sidebarSurface, contentSurface: contentSurface, raisedSurface: raisedSurface,
            userMessageSurface: userMessageSurface, line: line, selectedRowSurfaces: selectedRowSurfaces
        )
        func readable(_ text: UInt32) -> UInt32 {
            ThemeColorContrast.readableText(text, on: textSurfaces)
        }
        let readableInk = readable(seeds.ink)
        self.selectedRowSurfaces = selectedRowSurfaces
        self.textSurfaces = textSurfaces
        ink = readableInk
        inkForeground = ThemeColorContrast.readableText(seeds.inkForeground, on: [readableInk])
        terminal = TerminalColorScheme(
            foreground: ThemeColorContrast.readableText(seeds.terminal.foreground, on: [contentSurface]),
            selectionBackground: seeds.terminal.selectionBackground,
            selectionForeground: seeds.terminal.selectionForeground,
            ansiHexColors: seeds.terminal.ansiHexColors
        )
        let secondaryText = readable(ThemeColorContrast.blend(readableInk, with: contentSurface, fraction: 0.35))
        let tertiaryText = readable(ThemeColorContrast.blend(readableInk, with: contentSurface, fraction: 0.55))
        self.secondaryText = secondaryText
        let tertiaryIsFainter =
            ThemeColorContrast.ratio(tertiaryText, contentSurface)
            <= ThemeColorContrast.ratio(secondaryText, contentSurface)
        self.tertiaryText = tertiaryIsFainter ? tertiaryText : secondaryText
        warningText = readable(StatusHexColors.warning.value(isDark: isDark))
        errorText = readable(StatusHexColors.error.value(isDark: isDark))
        providerTextHexColors = Dictionary(
            uniqueKeysWithValues: ProviderBrand.allCases.map { provider in
                (provider, readable(provider.tintHexColor.value(isDark: isDark)))
            })
        tabGroupHexColors = TabGroupHexColors.readableColors(terminal: seeds.terminal, labelSurfaces: [contentSurface, sidebarSurface])
    }
}
