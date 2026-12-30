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
        await withTaskGroup(of: (conversations: [Conversation], failures: [String]).self) { group in
            for host in hosts {
                for provider in providers {
                    group.addTask { read(provider, on: host) }
                }
            }
            return await group.reduce(into: ([], [])) { found, read in
                found.0 += read.conversations
                found.1 += read.failures
            }
        }
    }

    private func read(
        _ provider: ConversationProvider, on host: SessionHost
    ) -> (conversations: [Conversation], failures: [String]) {
        func failure(_ reason: String) -> String { "Couldn’t read \(provider.rawValue)’s sessions on \(host.nameInSentence()): \(reason)" }
        do {
            switch host {
            case .thisMac:
                let adapters = adapters.filter { $0.provider == provider }
                let blockedLocations = adapters.flatMap(\.sessionLocations).compactMap(BlockedSessionLocation.init)
                return (try adapters.flatMap { try $0.discover() }, blockedLocations.map { failure($0.reason) })
            case .ssh(let destination): return (try readRemoteCopy(destination, provider), [])
            }
        } catch {
            return ([], [failure(error.localizedDescription)])
        }
    }
}
