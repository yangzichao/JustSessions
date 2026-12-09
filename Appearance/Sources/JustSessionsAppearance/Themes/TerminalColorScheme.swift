public struct TerminalColorScheme: Codable, Equatable, Sendable {
    public let foreground: UInt32
    public let selectionBackground: UInt32
    public let selectionForeground: UInt32
    public let ansiHexColors: [UInt32]

    public init(foreground: UInt32, selectionBackground: UInt32, selectionForeground: UInt32, ansiHexColors: [UInt32]) {
        self.foreground = foreground
        self.selectionBackground = selectionBackground
        self.selectionForeground = selectionForeground
        self.ansiHexColors = ansiHexColors
    }

    /// The selection's text color, darkened or lightened until it is readable on the selection. The terminal draws
    /// selected text in this one color, without the minimum contrast it keeps for other text, and some schemes'
    /// own pair falls short: Tokyo Night Day's is 3.3, and imported colors can be anything.
    public var readableSelectionForeground: UInt32 {
        ThemeColorContrast.readableText(selectionForeground, on: [selectionBackground])
    }
}
