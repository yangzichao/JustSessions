import CryptoKit
import Foundation
import SQLite3

enum OpenCodeConversationOutline {
    struct Prefix: Sendable {
        let record: Int
        let digest: Data
    }

    struct Read: Sendable {
        let outline: ConversationOutline
        let prefix: Prefix?
        let decodedRecordCount: Int
    }

    static func read(_ conversation: Conversation, extending previous: ConversationOutline, prefix saved: Prefix?) throws -> Read {
        let database = try OpenCodeDatabase.open(conversation.sourceFile)
        defer { sqlite3_close(database) }
        try OpenCodeDatabase.execute("BEGIN", in: database)
        defer { try? OpenCodeDatabase.execute("ROLLBACK", in: database) }
        let index = try OpenCodeTranscriptIndex.read(sessionID: conversation.sessionID, in: database)
        let limits = ConversationOutlineReader.pageLimits(for: .opencode)
        var hasher = SHA256()
        var hashedRecords = 0
        var decodedRecords = 0
        var builder = ConversationOutlineBuilder()
        var page: TranscriptPage?

        if let resume = ConversationOutlineBuilder.resumePoint(in: previous.blocks), let saved,
            saved.record == resume.record, saved.record <= index.messageIDs.count
        {
            try hash(0..<saved.record, of: index, sessionID: conversation.sessionID, in: database, into: &hasher)
            let checked = hasher
            if Data(checked.finalize()) == saved.digest {
                let tail = try OpenCodeTranscriptPageSource.read(
                    index, in: database,
                    request: .after(resume.record), limits: limits)
                decodedRecords += tail.records.count
                builder = ConversationOutlineBuilder(keeping: previous.blocks[..<resume.keptCount])
                hashedRecords = saved.record
                page = tail
            }
        }
        if page == nil {
            hasher = SHA256()
            page = try OpenCodeTranscriptPageSource.read(index, in: database, request: .first, limits: limits)
            decodedRecords += page!.records.count
        }
        var current = page!
        builder.append(current.entries)
        while current.hasLater {
            try Task.checkCancellation()
            current = try OpenCodeTranscriptPageSource.read(
                index, in: database,
                request: .after(current.records.upperBound), limits: limits)
            decodedRecords += current.records.count
            builder.append(current.entries)
        }

        let outline = ConversationOutline(blocks: builder.blocks)
        guard let resume = ConversationOutlineBuilder.resumePoint(in: outline.blocks) else {
            return Read(outline: outline, prefix: nil, decodedRecordCount: decodedRecords)
        }
        if resume.record < hashedRecords {
            hasher = SHA256()
            hashedRecords = 0
        }
        try hash(hashedRecords..<resume.record, of: index, sessionID: conversation.sessionID, in: database, into: &hasher)
        return Read(
            outline: outline, prefix: Prefix(record: resume.record, digest: Data(hasher.finalize())),
            decodedRecordCount: decodedRecords)
    }

    private static let prefixQuery = """
        SELECT m.id, m.time_created, m.visible_data, p.id, p.visible_data
        FROM (
            SELECT id, time_created, \(OpenCodeTranscriptMessage.dataProjection) AS visible_data
            FROM message WHERE session_id = ? ORDER BY time_created, id LIMIT ? OFFSET ?
        ) AS m
        LEFT JOIN (
            SELECT message_id, id, \(OpenCodeTranscriptParts.dataProjection) AS visible_data
            FROM part WHERE \(OpenCodeTranscriptParts.typeFilter)
        ) AS p ON p.message_id = m.id
        ORDER BY m.time_created, m.id, p.id
        """

    private static func sessionV2PrefixQuery(hasSessionPartTable: Bool) -> String {
        let parts =
            hasSessionPartTable
            ? """
            SELECT message_id, ordinal, \(OpenCodeSessionV2Projection.partData) AS visible_data
            FROM session_part WHERE \(OpenCodeSessionV2Projection.shownPartTypes)
            """
            : "SELECT NULL AS message_id, NULL AS ordinal, NULL AS visible_data WHERE 0"
        return """
            SELECT m.id, m.time_created, m.visible_data, p.ordinal, p.visible_data
            FROM (
                SELECT id, seq, time_created, \(OpenCodeSessionV2Projection.messageData) AS visible_data
                FROM session_message WHERE session_id = ? AND \(OpenCodeSessionV2Projection.shownMessageTypes)
                ORDER BY seq LIMIT ? OFFSET ?
            ) AS m
            LEFT JOIN (\(parts)) AS p ON p.message_id = m.id
            ORDER BY m.seq, p.ordinal
            """
    }

    private static func hash(
        _ records: Range<Int>, of index: OpenCodeTranscriptIndex, sessionID: String, in database: OpaquePointer,
        into hasher: inout SHA256
    ) throws {
        guard !records.isEmpty else { return }
        let query =
            switch index.schema {
            case .legacy: prefixQuery
            case .sessionV2: sessionV2PrefixQuery(hasSessionPartTable: try OpenCodeSchema.hasSessionPartTable(database))
            }
        let statement = try OpenCodeDatabase.prepare(query, in: database)
        defer { sqlite3_finalize(statement) }
        OpenCodeDatabase.bind(sessionID, at: 1, in: statement)
        sqlite3_bind_int64(statement, 2, Int64(records.count))
        sqlite3_bind_int64(statement, 3, Int64(records.lowerBound))
        var input = OpenCodeOutlinePrefixDigestInput(hasher: hasher)
        var messageID: String?
        var result = sqlite3_step(statement)
        while result == SQLITE_ROW {
            try Task.checkCancellation()
            let id = OpenCodeDatabase.text(statement, column: 0)
            if id != messageID {
                if messageID != nil { input.append(.messageEnd) }
                input.append(.messageStart)
                input.appendColumn(0, of: statement)
                input.appendInteger(UInt64(bitPattern: sqlite3_column_int64(statement, 1)))
                input.appendColumn(2, of: statement)
                messageID = id
            }
            if sqlite3_column_type(statement, 3) != SQLITE_NULL {
                input.append(.part)
                input.appendColumn(3, of: statement)
                input.appendColumn(4, of: statement)
            }
            result = sqlite3_step(statement)
        }
        guard result == SQLITE_DONE else { throw OpenCodeDatabaseError.unreadable }
        if messageID != nil { input.append(.messageEnd) }
        hasher = input.finish()
    }
}
