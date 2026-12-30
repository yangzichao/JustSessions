/// Four CLIs name the session in the environment of the commands its agent runs: seen in Claude Code 2.1.358, Codex 0.180,
/// OpenCode 2.4, and Antigravity 1.6.5. It finds that session in any terminal, and in a sandbox that keeps tmux out.
enum AskingAgentEnvironment {
    static let sessionIDVariables = [
        "CLAUDE_CODE_SESSION_ID", "CODEX_THREAD_ID", "OPENCODE_SESSION_ID", "ANTIGRAVITY_CONVERSATION_ID",
    ]

    static func sessionIDs(in environment: [String: String]) -> Set<String> {
        Set(sessionIDVariables.compactMap { environment[$0] })
    }
}
