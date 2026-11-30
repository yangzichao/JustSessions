import Foundation

struct ProjectFileNameSearcher: Sendable {
    let results: @Sendable (_ query: String, _ project: ProjectLocation) async throws -> ProjectFileNameSearchResults

    init(remoteRunner: RemoteHostCommandRunner = RemoteHostCommandRunner(cancelsWithTask: true)) {
        results = { query, project in
            try await ProjectFileBackgroundWork.run {
                switch project.host {
                case .thisMac:
                    try ThisMacProjectFileNameSearch.results(forFilesNamedLike: query, in: project.path)
                case .ssh(let destination):
                    try RemoteProjectFileNameSearch.results(
                        forFilesNamedLike: query, in: project.path, on: destination, runner: remoteRunner)
                }
            }
        }
    }
}
