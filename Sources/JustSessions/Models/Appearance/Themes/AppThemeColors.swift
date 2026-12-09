import JustSessionsAppearance
import SyntaxTint

struct AppThemeColors: Equatable, Sendable {
    let sidebarSurface: UInt32
    let contentSurface: UInt32
    let raisedSurface: UInt32
    let userMessageSurface: UInt32
    let ink: UInt32
    let inkForeground: UInt32
    let line: UInt32
    let terminal: TerminalColorScheme
    let tabGroupHexColors: [UInt32]
    let selectedRowSurfaces: [ProviderBrand?: UInt32]
    let textSurfaces: [UInt32]
    let secondaryText: UInt32
    let tertiaryText: UInt32
    let warningText: UInt32
    let errorText: UInt32
    let providerTextHexColors: [ProviderBrand: UInt32]
    let diffHexColors: DiffHexColors
    let syntaxHexColors: [SyntaxTokenKind: UInt32]
    let lineNumberText: UInt32

    let seeds: AppThemeSeeds

    init(seeds: AppThemeSeeds) {
        let interface = ThemeInterfaceColors(seeds: seeds)
        self.seeds = seeds
        sidebarSurface = interface.sidebarSurface
        contentSurface = interface.contentSurface
        raisedSurface = interface.raisedSurface
        userMessageSurface = interface.userMessageSurface
        ink = interface.ink
        inkForeground = interface.inkForeground
        line = interface.line
        terminal = interface.terminal
        selectedRowSurfaces = interface.selectedRowSurfaces
        textSurfaces = interface.textSurfaces
        secondaryText = interface.secondaryText
        tertiaryText = interface.tertiaryText
        warningText = interface.warningText
        errorText = interface.errorText
        providerTextHexColors = interface.providerTextHexColors
        tabGroupHexColors = Self.tabGroupColors(
            terminal: seeds.terminal, labelSurfaces: [interface.contentSurface, interface.sidebarSurface]
        )
        let diffHexColors = Self.diffColors(
            contentSurface: interface.contentSurface, secondaryText: interface.secondaryText, isDark: interface.isDark)
        self.diffHexColors = diffHexColors
        let codeSurfaces = [
            interface.contentSurface, interface.raisedSurface, diffHexColors.addedLineSurface, diffHexColors.removedLineSurface,
        ]
        syntaxHexColors = Self.syntaxColors(terminal: seeds.terminal, comment: interface.tertiaryText, codeSurfaces: codeSurfaces)
        lineNumberText = ThemeColorContrast.readableText(interface.tertiaryText, on: codeSurfaces)
    }
}
