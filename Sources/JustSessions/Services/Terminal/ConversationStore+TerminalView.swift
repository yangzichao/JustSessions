extension ConversationStore {
    func followTerminalView(of tab: TerminalSession) {
        followLightDarkChanges(of: tab)
        returnToTheBottomOnceKeptSelectionIsCopied(in: tab)
    }
}
