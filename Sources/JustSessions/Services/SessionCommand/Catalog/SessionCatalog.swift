import Foundation

struct SessionCatalog: Sendable {
    struct Listing: Sendable {
        let project: ProjectLocation?
        let sessions: [CatalogedSession]
        let knowsWhatRuns: Bool
        let failures: [String]

        var place: String { project.map { "in \($0.copyablePath)" } ?? "in any project" }
    }

    var adapters: [any ConversationAdapter] = [
        ClaudeAdapter(), CodexAdapter(), AntigravityAdapter(), KiroAdapter(), OpenCodeAdapter(), PiAdapter(),
    ]
    var customizations = SessionCatalogCustomizations.saved()
    var readRemoteCopy: @Sendable (String, ConversationProvider) throws -> [Conversation] = {
        try RemoteSessionDiscovery().readMirror(host: $0, provider: $1)
    }
    var runningSessions: @Sendable () -> RunningAppSessions = { RunningAppSessions.onThisMac() }
    var workingDirectory = FileManager.default.currentDirectoryPath
    var homeDirectory = NSHomeDirectory()

    func listing(in scope: SessionCatalogScope) async throws -> Listing {
        async let running = runningSessions()
        let namedProject = try namedProject(in: scope)
        let found = await conversations(on: hosts(for: scope, namedProject: namedProject), of: providers(for: scope))
        let catalog = await SessionCatalogEntries(conversations: found.conversations, running: running, customizations: customizations)
        let project: ProjectLocation? =
            switch scope.projects {
            case .all: nil
            case .named: namedProject
            case .current: catalog.currentProject(workingDirectory: workingDirectory, homeDirectory: homeDirectory)
            }
        return Listing(
            project: project, sessions: catalog.sessions(inProjectWithKey: project?.key, includingArchived: scope.includesArchived),
            knowsWhatRuns: catalog.running.tmuxSessionNames != nil, failures: found.failures)
    }

    private func namedProject(in scope: SessionCatalogScope) throws -> ProjectLocation? {
        guard case .named(let name) = scope.projects else { return nil }
        guard let separator = name.range(of: ":/"), !name[..<separator.lowerBound].contains("/") else {
            let path = URL(fileURLWithPath: name, relativeTo: URL(fileURLWithPath: workingDirectory, isDirectory: true)).path
            return ProjectLocation(host: .thisMac, path: ProjectLocation(host: .thisMac, path: path).key)
        }
        let host = String(name[..<separator.lowerBound])
        guard customizations.remoteHosts.contains(host) else {
            throw SessionCommandUsageError(message: "“\(host)” isn’t one of the SSH hosts in JustSessions.")
        }
        return ProjectLocation(host: .ssh(host), path: String(name[name.index(after: separator.lowerBound)...]))
    }

    private func hosts(for scope: SessionCatalogScope, namedProject: ProjectLocation?) -> [SessionHost] {
        guard scope.projects == .all else { return [namedProject?.host ?? .thisMac] }
        return [.thisMac] + customizations.remoteHosts.map(SessionHost.ssh)
    }

    private func providers(for scope: SessionCatalogScope) -> [ConversationProvider] {
        if let provider = scope.provider { return [provider] }
        return ConversationProvider.allCases.filter { !customizations.hiddenProviders.hides($0) }
    }

    private func conversations(
        on hosts: [SessionHost], of providers: [ConversationProvider]
    ) async -> (conversations: [Conversation], failures: [String]) {
        await withTaskGroup(of: Result<[Conversation], ReadFailure>.self) { group in
            for host in hosts {
                for provider in providers {
                    group.addTask {
                        do {
                            return .success(try read(provider, on: host))
                        } catch {
                            return .failure(ReadFailure(provider: provider, host: host, reason: error.localizedDescription))
                        }
                    }
                }
            }
            return await group.reduce(into: ([], [])) { found, result in
                switch result {
                case .success(let conversations): found.0 += conversations.filter { !$0.isSubagent }
                case .failure(let failure): found.1.append(failure.text)
                }
            }
        }
    }

    private func read(_ provider: ConversationProvider, on host: SessionHost) throws -> [Conversation] {
        switch host {
        case .thisMac: try adapters.filter { $0.provider == provider }.flatMap { try $0.discover() }
        case .ssh(let destination): try readRemoteCopy(destination, provider)
        }
    }

    private struct ReadFailure: Error {
        let provider: ConversationProvider
        let host: SessionHost
        let reason: String

        var text: String { "Couldn’t read \(provider.rawValue)’s sessions on \(host.nameInSentence): \(reason)" }
    }
}
