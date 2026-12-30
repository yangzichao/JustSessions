import Foundation

@testable import JustSessions

struct SessionCommandFixture {
    let root: URL
    let appProject: URL
    let otherProject: URL

    init() throws {
        root = try makeTemporaryDirectory().resolvingSymlinksInPath()
        appProject = root.appendingPathComponent("work/app")
        otherProject = root.appendingPathComponent("work/other")
        for project in [appProject, otherProject] {
            try FileManager.default.createDirectory(
                at: project.appendingPathComponent("Sources/Deep"), withIntermediateDirectories: true)
        }
    }

    func remove() {
        try? FileManager.default.removeItem(at: root)
    }

    @discardableResult
    func addSession(in project: URL, prompts: [String], at timestamp: String = "2026-12-01T10:00:00Z") throws -> String {
        let sessionID = UUID().uuidString.lowercased()
        let folder = root.appendingPathComponent(".claude/projects/\(project.lastPathComponent)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let lines = try prompts.flatMap { prompt in
            [
                try Self.line(role: "user", content: prompt, project: project, timestamp: timestamp),
                try Self.line(role: "assistant", content: "Answer to \(prompt)", project: project, timestamp: timestamp),
            ]
        }
        try (lines.joined(separator: "\n") + "\n")
            .write(to: folder.appendingPathComponent("\(sessionID).jsonl"), atomically: true, encoding: .utf8)
        return sessionID
    }

    func catalog(workingDirectory: URL? = nil, running: RunningAppSessions = .none) -> SessionCatalog {
        SessionCatalog(
            adapters: [ClaudeAdapter(configurationDirectory: root.appendingPathComponent(".claude"))],
            customizations: SessionCatalogCustomizations(), readRemoteCopy: { _, _ in [] }, runningSessions: { running },
            workingDirectory: (workingDirectory ?? appProject).path, homeDirectory: root.path)
    }

    func messageCache() -> SessionMessageTextCache {
        SessionMessageTextCache(directory: root.appendingPathComponent("SessionMessages"))
    }

    private static func line(role: String, content: String, project: URL, timestamp: String) throws -> String {
        let record: [String: Any] = [
            "type": role, "cwd": project.path, "timestamp": timestamp,
            "message": ["role": role, "content": [["type": "text", "text": content]]],
        ]
        return String(decoding: try JSONSerialization.data(withJSONObject: record), as: UTF8.self)
    }
}

extension Array where Element == CatalogedSession {
    var sessionIDs: [String] { map(\.conversation.sessionID) }
}
