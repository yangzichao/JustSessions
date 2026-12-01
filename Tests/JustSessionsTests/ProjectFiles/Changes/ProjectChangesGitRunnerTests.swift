import Testing

@testable import JustSessions

struct ProjectChangesGitRunnerTests {
    private static func runner(returning result: (exitStatus: Int32, output: String)?) -> ProjectChangesGitRunner {
        ProjectChangesGitRunner { _, _, _ in result }
    }

    @Test func eachExitStatusNamesWhatWentWrong() {
        let host = SessionHost.ssh("devbox")
        func error(for result: (exitStatus: Int32, output: String)?) -> ProjectChangesError? {
            do {
                _ = try Self.runner(returning: result).output(of: "", arguments: ["/work/app"], on: host)
                return nil
            } catch {
                return error as? ProjectChangesError
            }
        }

        #expect(error(for: nil) == .didNotFinish(host: host))
        #expect(error(for: (255, "ssh: connect to host devbox port 22: Connection refused")) == .couldNotConnect(host: "devbox"))
        #expect(error(for: (ProjectChangesGitScripts.missingFolderExitStatus, "")) == .missingFolder("/work/app"))
        #expect(error(for: (ProjectChangesGitScripts.gitMissingExitStatus, "")) == .gitMissing(host: host))
        #expect(error(for: (ProjectChangesGitScripts.notRepositoryExitStatus, "")) == .notRepository)
        #expect(error(for: (1, "boom")) == .failed(output: "boom"))
        #expect(error(for: (0, "fine")) == nil)
    }
}
