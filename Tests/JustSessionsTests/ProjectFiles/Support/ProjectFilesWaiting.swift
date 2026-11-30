import Foundation

@MainActor
enum ProjectFilesWaiting {
    /// Polls on the main actor, which other tests can hold for many seconds in a full run, so the limit is generous.
    static func until(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(60)
        while !condition(), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
    }
}
