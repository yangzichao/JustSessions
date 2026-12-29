extension ConversationProvider {
    /// Neighbors in a stacked bar whose brand colors stay apart for color-blind readers too.
    static let chartOrder: [ConversationProvider] = [.codex, .claude, .opencode, .antigravity, .kiro, .pi]

    var chartPosition: Int { Self.chartOrder.firstIndex(of: self) ?? Self.chartOrder.count }
}
