@testable import JustSessions

@MainActor
final class FakeProjectChangesReader {
    var changesByProjectPath: [String: Result<ProjectChanges, ProjectChangesError>] = [:]
    var diffsByPath: [String: ProjectFileDiff] = [:]
    var holdsChanges = false
    private(set) var changesReads: [String] = []
    private(set) var diffReads: [String] = []
    private var heldChanges: [CheckedContinuation<Void, Never>] = []

    var heldChangesCount: Int { heldChanges.count }

    var reader: ProjectChangesReader {
        ProjectChangesReader(
            changes: { projectPath, _ in try await self.changes(inProject: projectPath) },
            diff: { change, _, _ in try await self.diff(of: change) })
    }

    func releaseHeldChanges() {
        let held = heldChanges
        heldChanges = []
        for continuation in held { continuation.resume() }
    }

    static func changes(_ paths: [String], repositoryPath: String = "/work/app") -> ProjectChanges {
        ProjectChanges(
            repositoryPath: repositoryPath, branch: .named("main"), ahead: nil, behind: nil,
            changes: paths.map { ProjectChange(path: $0, kind: .modified, lineCounts: .init(added: 1, removed: 0)) },
            hasMoreChanges: false)
    }

    private func changes(inProject projectPath: String) async throws -> ProjectChanges {
        changesReads.append(projectPath)
        if holdsChanges { await withCheckedContinuation { heldChanges.append($0) } }
        return try (changesByProjectPath[projectPath] ?? .failure(.notRepository)).get()
    }

    private func diff(of change: ProjectChange) async throws -> ProjectFileDiff {
        diffReads.append(change.path)
        guard let diff = diffsByPath[change.path] else { throw ProjectChangesError.failed(output: "no diff") }
        return diff
    }
}
