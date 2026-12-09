public struct AppThemeSeeds: Equatable, Sendable {
    public var sidebarSurface: UInt32
    public var contentSurface: UInt32
    public var raisedSurface: UInt32
    public var userMessageSurface: UInt32
    public var ink: UInt32
    public var inkForeground: UInt32
    public var line: UInt32
    public var terminal: TerminalColorScheme

    public init(
        sidebarSurface: UInt32, contentSurface: UInt32, raisedSurface: UInt32, userMessageSurface: UInt32,
        ink: UInt32, inkForeground: UInt32, line: UInt32, terminal: TerminalColorScheme
    ) {
        self.sidebarSurface = sidebarSurface
        self.contentSurface = contentSurface
        self.raisedSurface = raisedSurface
        self.userMessageSurface = userMessageSurface
        self.ink = ink
        self.inkForeground = inkForeground
        self.line = line
        self.terminal = terminal
    }
}
