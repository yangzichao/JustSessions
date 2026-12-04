import Foundation
import SQLite3

/// Pages through one session in OpenCode's database. Each record is one message, numbered by its position in the
/// session; OpenCode only adds messages at the end, so the numbers stay put while the session grows. A page reads the
/// data of only its own messages, so a page of a long session costs about as much as one of a short session.
enum OpenCodeTranscriptPageSource {
    static func read(_ file: URL, sessionID: String, request: TranscriptPageRequest, limits: TranscriptPageLimits) throws -> TranscriptPage
    {
        let database = try OpenCodeDatabase.open(file)
        defer { sqlite3_close(database) }
        try OpenCodeDatabase.execute("BEGIN", in: database)
        defer { try? OpenCodeDatabase.execute("ROLLBACK", in: database) }
        let index = try OpenCodeTranscriptIndex.read(sessionID: sessionID, in: database)
        return try read(index, in: database, request: request, limits: limits)
    }

    static func read(
        _ index: OpenCodeTranscriptIndex, in database: OpaquePointer,
        request: TranscriptPageRequest, limits: TranscriptPageLimits
    ) throws -> TranscriptPage {
        let records = try OpenCodeTranscriptRecordReader(schema: index.schema, in: database)
        defer { records.close() }
        return try TranscriptPageReader.read(request, recordCount: index.recordCount, limits: limits, sourceID: { $0 }) { position in
            try autoreleasepool {
                var builder = TranscriptBuilder(maximumEntryCount: .max, maximumTextLength: limits.maximumTextLength)
                guard index.messageIDs.indices.contains(position) else {
                    OpenCodeTranscriptReader.appendUndoneMessagesNote(to: &builder)
                    return (builder.build().entries, 0)
                }
                let byteCount = try records.appendMessage(id: index.messageIDs[position], to: &builder)
                return (builder.build().entries, byteCount)
            }
        }
    }
}
