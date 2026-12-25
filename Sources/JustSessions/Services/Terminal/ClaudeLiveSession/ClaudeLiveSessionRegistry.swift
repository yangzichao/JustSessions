import Foundation

/// Reads Claude Code's live process registry: one JSON file per running `claude` process, named by its pid.
struct ClaudeLiveSessionRegistry: Sendable {
    private static let recordCache = ClaudeLiveSessionRecordCache()

    let sessionsDirectory: URL

    init(configurationDirectory: URL = ClaudeAdapter.defaultConfigurationDirectory) {
        self.sessionsDirectory = configurationDirectory.appendingPathComponent("sessions", isDirectory: true)
    }

    func record(forProcessID processID: Int32) -> ClaudeLiveSessionRecord? {
        guard processID > 0 else { return nil }
        return Self.recordCache.record(inFile: sessionsDirectory.appendingPathComponent("\(processID).json", isDirectory: false)) { file in
            (try? Data(contentsOf: file)).flatMap(ClaudeLiveSessionRecord.init(jsonData:))
        }
    }

    func firstRecord(amongProcessIDs processIDs: [Int32]) -> ClaudeLiveSessionRecord? {
        processIDs.lazy.compactMap { record(forProcessID: $0) }.first
    }
}
