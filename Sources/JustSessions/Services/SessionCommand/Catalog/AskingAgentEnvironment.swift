/// Five CLIs name the session in the environment of the commands its agent runs: seen in Claude Code 2.1.358, Codex 0.180,
/// OpenCode 2.7, Antigravity 1.6.6, and Pi 1.12. It finds that session in any terminal, and in a sandbox that keeps tmux
/// out. A subagent's commands name the subagent's own session, except in Claude Code, which names the main one, and
/// Antigravity, which names both.
enum AskingAgentEnvironment {
    static let sessionIDVariables = [
        "CLAUDE_CODE_SESSION_ID", "CODEX_THREAD_ID", "OPENCODE_SESSION_ID", "ANTIGRAVITY_CONVERSATION_ID",
        "ANTIGRAVITY_ROOT_CONVERSATION_ID", "PI_SESSION_ID",
    ]

    static func sessionIDs(in environment: [String: String]) -> Set<String> {
        Set(sessionIDVariables.compactMap { environment[$0] })
    }
}
