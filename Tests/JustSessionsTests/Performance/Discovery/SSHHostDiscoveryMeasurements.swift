import Foundation
import Testing

@testable import JustSessions

/// Lists the copy of an SSH host whose projects are under `/home`, where macOS mounts folders on demand.
@Suite(.serialized)
struct SSHHostDiscoveryMeasurements {
    private static let sessionCount = 200

    @Test func listingAHostWithProjectsUnderHome() throws {
        guard ProcessInfo.processInfo.environment["JUSTSESSIONS_PERF"] != nil else { return }
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let mirror = RemoteSessionMirror(cacheRoot: folder)
        let projects = mirror.mirrorDirectory(host: "devbox", provider: .claude).appendingPathComponent("projects")
        for number in 0..<Self.sessionCount {
            let path = "/home/ubuntu/project-\(number % 20)"
            let project = projects.appendingPathComponent(path.replacingOccurrences(of: "/", with: "-"))
            try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
            let line = #"{"type":"user","cwd":"\#(path)","timestamp":"2026-12-01T10:00:00.000Z","message":{"role":"user","content":"Hi"}}"#
            try Data((line + "\n").utf8).write(to: project.appendingPathComponent(UUID().uuidString.lowercased() + ".jsonl"))
        }
        let discovery = RemoteSessionDiscovery(mirror: mirror, status: { _ in nil })

        for run in ["first", "second"] {
            let start = ContinuousClock.now
            let conversations = try discovery.readMirror(host: "devbox")
            perfReport("SSH host, \(Self.sessionCount) sessions under /home", "listing its copy, \(run) time", ContinuousClock.now - start)
            #expect(conversations.count == Self.sessionCount)
        }
    }
}
