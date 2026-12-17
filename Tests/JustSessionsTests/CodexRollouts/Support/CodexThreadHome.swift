import Foundation

@testable import JustSessions

/// A Codex home that saves threads, forks, reverts and compressed rollouts as Codex 0.178 does.
final class CodexThreadHome {
    struct Rollout {
        let threadID: String
        let rolloutID: String
        let firstOrdinal: Int
        let lines: [Data]
        var file: URL

        func base(after lineCountWithSessionMeta: Int) -> (ordinal: Int, byteOffset: Int) {
            (firstOrdinal + lineCountWithSessionMeta, lines.prefix(lineCountWithSessionMeta).reduce(0) { $0 + $1.count })
        }
    }

    let root: URL
    let codexDirectory: URL
    let projectPath: String
    private var savedRolloutCount = 0

    convenience init() throws {
        let root = try makeTemporaryDirectory()
        try self.init(root: root, projectPath: root.appendingPathComponent("parser").path)
    }

    init(root: URL, projectPath: String) throws {
        self.root = root
        self.projectPath = projectPath
        codexDirectory = root.appendingPathComponent(".codex")
        for folder in [projectPath, codexDirectory.appendingPathComponent("sessions").path] {
            try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        }
    }

    func remove() { try? FileManager.default.removeItem(at: root) }

    func startThread(_ lines: [CodexThreadLine]) throws -> Rollout {
        let id = nextID()
        return try save(lines, threadID: id, rolloutID: id)
    }

    func fork(
        _ parent: Rollout, after lineCount: Int, then lines: [CodexThreadLine], moreFields: String = "", endByteOffset: Int? = nil
    ) throws -> Rollout {
        let id = nextID()
        let base = parent.base(after: lineCount)
        return try save(
            lines, threadID: id, rolloutID: id, firstOrdinal: base.ordinal,
            fields: #","forked_from_id":"\#(parent.threadID)","forked_from_ordinal_exclusive":\#(base.ordinal)\#(moreFields)"#
                + Self.historyBase(rolloutID: parent.rolloutID, ordinal: base.ordinal, byteOffset: endByteOffset ?? base.byteOffset))
    }

    /// The rollout the thread was in stays where it is.
    func revert(_ rollout: Rollout, to lineCount: Int, then lines: [CodexThreadLine]) throws -> Rollout {
        let base = rollout.base(after: lineCount)
        return try save(
            lines, threadID: rollout.threadID, rolloutID: nextID(), firstOrdinal: base.ordinal,
            fields: Self.historyBase(rolloutID: rollout.rolloutID, ordinal: base.ordinal, byteOffset: base.byteOffset))
    }

    /// Codex keeps the modification time, so a session stays where it was in the list.
    func compress(_ rollout: Rollout) throws -> Rollout {
        try replace(
            rollout, with: CodexRolloutFile.compressedForm(of: rollout.file), ZstandardCompression.compress(Data(rollout.lines.joined())))
    }

    func decompress(_ rollout: Rollout) throws -> Rollout {
        try replace(rollout, with: CodexRolloutFile.plainForm(of: rollout.file), Data(rollout.lines.joined()))
    }

    func archive(_ rollout: Rollout) throws -> Rollout {
        let archive = codexDirectory.appendingPathComponent("archived_sessions")
        try FileManager.default.createDirectory(at: archive, withIntermediateDirectories: true)
        var archived = rollout
        archived.file = archive.appendingPathComponent(rollout.file.lastPathComponent)
        try FileManager.default.moveItem(at: rollout.file, to: archived.file)
        return archived
    }

    /// Codex goes on with a compressed rollout by making it plain first.
    func goOn(with rollout: Rollout, _ lines: [CodexThreadLine]) throws -> Rollout {
        let plain = CodexRolloutFile.isCompressed(rollout.file) ? try decompress(rollout) : rollout
        let added = lines.enumerated().map { Data($1.text(ordinal: rollout.firstOrdinal + rollout.lines.count + $0).utf8) }
        let handle = try FileHandle(forWritingTo: plain.file)
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(added.joined()))
        return Rollout(
            threadID: plain.threadID, rolloutID: plain.rolloutID, firstOrdinal: plain.firstOrdinal, lines: plain.lines + added,
            file: plain.file)
    }

    var adapter: CodexAdapter { CodexAdapter(codexDirectory: codexDirectory) }

    func listed(_ rollout: Rollout) throws -> Conversation? {
        try adapter.discover().first { $0.sessionID == rollout.threadID }
    }

    private func save(
        _ lines: [CodexThreadLine], threadID: String, rolloutID: String, firstOrdinal: Int = 0, fields: String = ""
    ) throws -> Rollout {
        let day = String(format: "%02d", savedRolloutCount)
        let folder = codexDirectory.appendingPathComponent("sessions/2026/12/\(day)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let id = rolloutID == threadID ? threadID : "\(threadID)_\(rolloutID)"
        let meta = CodexThreadLine(
            type: "session_meta",
            payload: #"{"id":"\#(threadID)","cwd":"\#(projectPath)","cli_version":"0.178.0","history_mode":"paginated"\#(fields)}"#)
        let rollout = Rollout(
            threadID: threadID, rolloutID: rolloutID, firstOrdinal: firstOrdinal,
            lines: ([meta] + lines).enumerated().map { Data($1.text(ordinal: firstOrdinal + $0).utf8) },
            file: folder.appendingPathComponent("rollout-2026-12-\(day)T10-00-00-\(id).jsonl"))
        try Data(rollout.lines.joined()).write(to: rollout.file)
        let modifiedAt = Date(timeIntervalSince1970: 1_790_000_000 + Double(savedRolloutCount) * 60)
        try FileManager.default.setAttributes([.modificationDate: modifiedAt], ofItemAtPath: rollout.file.path)
        return rollout
    }

    private func replace(_ rollout: Rollout, with file: URL, _ contents: Data) throws -> Rollout {
        let modifiedAt = try FileManager.default.attributesOfItem(atPath: rollout.file.path)[.modificationDate]
        try contents.write(to: file)
        try FileManager.default.setAttributes([.modificationDate: modifiedAt as Any], ofItemAtPath: file.path)
        if file != rollout.file { try FileManager.default.removeItem(at: rollout.file) }
        var replaced = rollout
        replaced.file = file
        return replaced
    }

    /// UUIDv7, whose text sorts by when it was made.
    private func nextID() -> String {
        savedRolloutCount += 1
        return String(format: "01a0%04x", savedRolloutCount) + "-0000-7" + UUID().uuidString.lowercased().dropFirst(15)
    }

    private static func historyBase(rolloutID: String, ordinal: Int, byteOffset: Int) -> String {
        #","history_base":{"thread_id":"\#(rolloutID)","end_ordinal_exclusive":\#(ordinal),"end_byte_offset":\#(byteOffset)}"#
    }
}
