import Foundation
import SQLite3

struct OpenCodeTranscriptRecordReader {
    private enum Readers {
        case legacy(messages: OpenCodeTranscriptMessageReader, parts: OpaquePointer)
        case sessionV2(OpenCodeSessionV2MessageReader)
    }

    private let readers: Readers

    init(schema: OpenCodeSchema, in database: OpaquePointer) throws {
        switch schema {
        case .legacy:
            let messages = try OpenCodeTranscriptMessageReader(in: database)
            do {
                readers = .legacy(messages: messages, parts: try OpenCodeDatabase.prepare(OpenCodeTranscriptParts.query, in: database))
            } catch {
                messages.close()
                throw error
            }
        case .sessionV2:
            readers = .sessionV2(try OpenCodeSessionV2MessageReader(in: database))
        }
    }

    /// Returns how many bytes of data it read for the message.
    func appendMessage(id messageID: String, to builder: inout TranscriptBuilder) throws -> Int {
        switch readers {
        case .legacy(let messages, let partsStatement):
            guard let message = try messages.message(id: messageID) else { return 0 }
            let read = try OpenCodeTranscriptParts.read(messageID: message.id, with: partsStatement)
            OpenCodeTranscriptReader().append(message, parts: read.parts, to: &builder)
            return read.byteCount
        case .sessionV2(let messages):
            guard let read = try messages.message(id: messageID) else { return 0 }
            OpenCodeSessionV2Entries.append(read.message, to: &builder)
            return read.byteCount
        }
    }

    func close() {
        switch readers {
        case .legacy(let messages, let partsStatement):
            messages.close()
            sqlite3_finalize(partsStatement)
        case .sessionV2(let messages):
            messages.close()
        }
    }
}
