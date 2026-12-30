import Foundation

/// Asks the CLIs on this Mac, which sign in to their providers themselves, so the app never reads a login. No request
/// starts a turn or saves a session.
struct PlanLimitsAsker: Sendable {
    static let timeout: TimeInterval = 20

    var commandResolver = NativeCLICommandResolver()

    func ask(_ provider: ConversationProvider) -> PlanLimitsAnswer {
        guard let executablePath = commandResolver.executablePath(named: provider.executableName) else { return .noPlanLimits }
        switch provider {
        case .claude:
            return exchange(with: executablePath, arguments: ClaudePlanLimitsReply.arguments)
                .answer(to: ClaudePlanLimitsReply.requests, reading: ClaudePlanLimitsReply.answer) ?? .noAnswer
        case .codex:
            return exchange(with: executablePath, arguments: CodexPlanLimitsReply.arguments)
                .answer(to: CodexPlanLimitsReply.requests, reading: CodexPlanLimitsReply.answer) ?? .noAnswer
        case .antigravity:
            let output = BoundedProcessRunner.output(
                ofExecutable: executablePath, arguments: AntigravityPlanLimitsReply.arguments, environment: environment,
                workingDirectory: Self.emptyFolder, includesStandardError: true, timeout: Self.timeout, cancelsWithTask: true)
            return output.map(AntigravityPlanLimitsReply.answer) ?? .noAnswer
        case .kiro, .opencode, .pi:
            return .noPlanLimits
        }
    }

    private func exchange(with executablePath: String, arguments: [String]) -> LineExchange {
        LineExchange(
            executablePath: executablePath, arguments: arguments, environment: environment,
            workingDirectory: Self.emptyFolder, timeout: Self.timeout)
    }

    private var environment: [String: String] {
        var environment = ClaudeCodeSessionEnvironment.removingSessionVariables(from: commandResolver.inheritedEnvironment)
        environment["PATH"] = commandResolver.pathEnvironmentValue
        environment["TMUX"] = nil
        environment["TMUX_PANE"] = nil
        return environment
    }

    /// No project's settings, instructions, or MCP servers load from here.
    private static var emptyFolder: URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("JustSessions-plan-limits", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}
