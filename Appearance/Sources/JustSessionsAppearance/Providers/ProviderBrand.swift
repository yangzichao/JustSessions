public enum ProviderBrand: String, CaseIterable, Sendable {
    case claude = "Claude Code"
    case codex = "Codex"
    case antigravity = "Antigravity"
    case kiro = "Kiro CLI"
    case opencode = "OpenCode"
    case pi = "Pi"

    public var tintHexColor: AdaptiveHexColor {
        switch self {
        case .claude: AdaptiveHexColor(light: 0xFF8A1F, dark: 0xFF9C45)
        case .codex: AdaptiveHexColor(light: 0x2F6BFF, dark: 0x5C8CFF)
        case .antigravity: AdaptiveHexColor(light: 0xA64DF0, dark: 0xBA78F5)
        case .kiro: AdaptiveHexColor(light: 0xE0408A, dark: 0xF0679F)
        case .opencode: AdaptiveHexColor(light: 0x12A08F, dark: 0x3CC4B2)
        case .pi: AdaptiveHexColor(light: 0x3F9F2F, dark: 0x6CC25A)
        }
    }

    public var icon: ProviderIconArtwork {
        switch self {
        case .claude: .systemSymbol("asterisk")
        case .codex: .drawing(.codexPromptHexagon)
        case .antigravity: .systemSymbol("sparkle")
        case .kiro: .drawing(.kiroGhost)
        case .opencode: .drawing(.openCodeBlockRing)
        case .pi: .systemSymbol("pi")
        }
    }
}
