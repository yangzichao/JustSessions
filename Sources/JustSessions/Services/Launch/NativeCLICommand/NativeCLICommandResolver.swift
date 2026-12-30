import Foundation

struct NativeCLICommandResolver: Sendable {
    let inheritedEnvironment: [String: String]
    let bundledTmuxRuntime: BundledTmuxRuntime?
    let tmuxSelection = ThisMacTmuxSelection()
    let liveSessionReporting: LiveSessionReporting?
    let sessionCommandPath: String?
    private let searchDirectoriesOverride: [String]?

    init(
        searchDirectories: [String]? = nil,
        inheritedEnvironment: [String: String] = ProcessInfo.processInfo.environment,
        bundledTmuxDirectory: URL? = BundledTmuxRuntime.appBundleDirectory,
        liveSessionReporting: LiveSessionReporting? = .ofThePackagedApp,
        sessionCommandPath: String? = SessionCommand.packagedExecutablePath
    ) {
        self.inheritedEnvironment = inheritedEnvironment
        self.bundledTmuxRuntime = bundledTmuxDirectory.map { BundledTmuxRuntime(directory: $0) }
        self.liveSessionReporting = liveSessionReporting
        self.sessionCommandPath = sessionCommandPath
        self.searchDirectoriesOverride = searchDirectories
    }

    var fileManager: FileManager { .default }

    var searchDirectories: [String] {
        searchDirectoriesOverride
            ?? CLISearchDirectories.standard(
                inheritedEnvironment: inheritedEnvironment,
                fileManager: fileManager
            )
    }

    /// PATH for spawned CLIs, so npm-installed ones can find `node` via `#!/usr/bin/env node`.
    var pathEnvironmentValue: String {
        searchDirectories.joined(separator: ":")
    }

    var environmentOfATab: [String: String] {
        var environment = TerminalColorEnvironment.embeddedTerminalEnvironment(from: inheritedEnvironment)
        if let sessionCommandPath { environment[SessionCommand.executableVariable] = sessionCommandPath }
        return environment
    }

    func resolve(
        conversation: Conversation,
        action: ConversationAction,
        adapter: any ConversationAdapter,
        startCommand: String? = nil
    ) throws -> NativeCLICommand {
        try resolve(
            provider: conversation.provider,
            projectPath: conversation.projectPath,
            arguments: adapter.arguments(for: conversation, action: action),
            launchEnvironment: adapter.environment(for: conversation, action: action),
            startCommand: startCommand
        )
    }

    func resolveNewSession(
        provider: ConversationProvider,
        projectPath: String,
        startCommand: String? = nil
    ) throws -> NativeCLICommand {
        try resolve(provider: provider, projectPath: projectPath, arguments: [], launchEnvironment: [:], startCommand: startCommand)
    }

    private func resolve(
        provider: ConversationProvider,
        projectPath: String,
        arguments: [String],
        launchEnvironment: [String: String],
        startCommand: String?
    ) throws -> NativeCLICommand {
        try requireProjectDirectory(projectPath)

        let customStartCommand = CLIStartCommandLine.customCommand(startCommand)
        guard
            let executablePath = customStartCommand == nil
                ? executablePath(named: provider.executableName)
                : CLIStartCommandLine.thisMacShellPath
        else {
            throw NativeCLICommandError.missingExecutable(provider.executableName)
        }

        var environment = environmentOfATab
        environment["PATH"] = pathEnvironmentValue
        let reporterLaunch = liveSessionReporting?.launchAdditions(for: provider, environment: environment)
        environment.merge(reporterLaunch?.environment ?? [:]) { _, reporterValue in reporterValue }
        environment.merge(launchEnvironment) { _, launchValue in launchValue }
        // Codex names the thread its CLI is in only in the terminal title, and only when asked.
        let followingArguments = provider == .codex ? CodexThreadTitle.launchArguments : reporterLaunch?.arguments ?? []

        return NativeCLICommand(
            executablePath: executablePath,
            arguments: customStartCommand.map {
                CLIStartCommandLine.thisMacShellArguments(
                    startCommand: $0,
                    arguments: followingArguments + provider.argumentsAfterCustomStartCommand(arguments)
                )
            } ?? followingArguments + arguments,
            workingDirectory: projectPath,
            environment: NativeCLICommand.environmentEntries(environment)
        )
    }

    func requireProjectDirectory(_ projectPath: String) throws {
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: projectPath, isDirectory: &isDirectory),
            isDirectory.boolValue
        else {
            throw NativeCLICommandError.missingProject(projectPath)
        }
    }

    func executablePath(named name: String) -> String? {
        let pathCandidates = searchDirectories.map { ($0 as NSString).appendingPathComponent(name) }
        let bundledCandidates = searchDirectoriesOverride == nil ? CLISearchDirectories.bundledExecutablePaths(named: name) : []
        return (pathCandidates + bundledCandidates).first { fileManager.isExecutableFile(atPath: $0) }
    }
}
