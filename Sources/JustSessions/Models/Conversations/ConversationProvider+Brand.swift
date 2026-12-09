import JustSessionsAppearance

extension ConversationProvider {
    var brand: ProviderBrand {
        switch self {
        case .claude: .claude
        case .codex: .codex
        case .antigravity: .antigravity
        case .kiro: .kiro
        case .opencode: .opencode
        case .pi: .pi
        }
    }
}
