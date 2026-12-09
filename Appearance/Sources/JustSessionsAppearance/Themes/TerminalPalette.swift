public struct TerminalPalette: Codable, Equatable, Sendable {
    public let background: UInt32
    public let scheme: TerminalColorScheme

    public init(background: UInt32, scheme: TerminalColorScheme) {
        self.background = background
        self.scheme = scheme
    }

    public var isDark: Bool {
        ThemeColorContrast.ratio(0xFFFFFF, background) > ThemeColorContrast.ratio(0x000000, background)
    }
}

extension ThemeInterfaceColors {
    public var terminalPalette: TerminalPalette {
        TerminalPalette(background: contentSurface, scheme: terminal)
    }
}
