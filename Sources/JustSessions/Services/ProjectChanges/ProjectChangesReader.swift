import Foundation

struct ProjectChangesReader: Sendable {
    let changes: @Sendable (_ projectPath: String, _ host: SessionHost) async throws -> ProjectChanges
    let diff: @Sendable (_ change: ProjectChange, _ repositoryPath: String, _ host: SessionHost) async throws -> ProjectFileDiff

    init(
        changes: @escaping @Sendable (_ projectPath: String, _ host: SessionHost) async throws -> ProjectChanges,
        diff: @escaping @Sendable (_ change: ProjectChange, _ repositoryPath: String, _ host: SessionHost) async throws -> ProjectFileDiff
    ) {
        self.changes = changes
        self.diff = diff
    }

    init(gitRunner: ProjectChangesGitRunner = ProjectChangesGitRunner()) {
        changes = { projectPath, host in
            try await ProjectFileBackgroundWork.run {
                let output = try gitRunner.output(of: ProjectChangesGitScripts.statusScript, arguments: [projectPath], on: host)
                guard let changes = GitStatusOutputParser.changes(inOutput: output) else {
                    throw ProjectChangesError.failed(output: output)
                }
                return changes
            }
        }
        diff = { change, repositoryPath, host in
            try await ProjectFileBackgroundWork.run {
                let output = try gitRunner.output(
                    of: ProjectChangesGitScripts.diffScript,
                    arguments: ProjectChangesGitScripts.diffArguments(for: change, inRepository: repositoryPath), on: host)
                guard let diff = GitDiffOutputParser.diff(inOutput: output) else { throw ProjectChangesError.failed(output: output) }
                return diff.withSyntaxTokens(forFileAt: change.path)
            }
        }
    }
}
