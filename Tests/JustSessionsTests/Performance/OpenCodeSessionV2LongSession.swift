import Foundation

/// A long OpenCode 2 session shaped like `OpenCodeTranscriptPagingMeasurements.addSession`'s: every tenth prompt
/// carries an attachment, every reply a tool call with long output and a text part, and every turn ends with an
/// `idle` message the preview skips.
enum OpenCodeSessionV2LongSession {
    static func add(_ sessionID: String, to database: OpenCodeSessionV2DatabaseFixture, messageCount: Int) throws {
        try database.addSession(sessionID)
        let attachment = #"{"data":"\#(String(repeating: "iVBORw0KGgo", count: 2_000))","mime":"image/png","source":{"type":"inline"}}"#
        var messages: [[Any?]] = []
        var parts: [[Any?]] = []
        for index in 0..<messageCount {
            let id = String(format: "msg_%06d", index)
            let seq = Int64(index * 3)
            let createdAt = Int64(1_796_000_000_000 + index * 1_000)
            if index % 2 == 0 {
                let files = index % 10 == 0 ? "[\(attachment)]" : "[]"
                messages.append([
                    id, sessionID, "user", seq, createdAt, createdAt,
                    #"{"text":"Prompt \#(index): tighten the settings layout and keep the sidebar width when the window narrows.","files":\#(files),"time":{"created":\#(createdAt)}}"#,
                ])
            } else {
                messages.append([
                    id, sessionID, "assistant", seq, createdAt, createdAt,
                    #"{"agent":"build","model":{"id":"claude-sonnet-4-5","providerID":"anthropic"},"content":[],"snapshot":{"start":"4b825dc6","end":"4b825dc6"},"finish":"stop","cost":0.0123,"tokens":{"input":1200,"output":340,"reasoning":0,"cache":{"read":45000,"write":1200}},"time":{"created":\#(createdAt),"completed":\#(createdAt + 900)}}"#,
                ])
                messages.append([
                    "\(id)_idle", sessionID, "idle", seq + 1, createdAt + 900, createdAt + 900, #"{"outcome":"succeeded"}"#,
                ])
                parts.append([
                    id, sessionID, Int64(0), "tool", createdAt,
                    #"{"type":"tool","id":"call_\#(index)","name":"edit","state":{"status":"completed","input":{"filePath":"Sources/App/Settings.swift"},"content":[{"type":"text","text":"\#(String(repeating: "updated ", count: 200))"}],"metadata":{"diff":"\#(String(repeating: "+ line\\n", count: 100))"}}}"#,
                ])
                parts.append([
                    id, sessionID, Int64(1), "text", createdAt,
                    #"{"type":"text","text":"Reply \#(index): the layout now keeps the sidebar width, and the settings fit at 800 points."}"#,
                ])
            }
        }
        try database.rows.execute("INSERT INTO session_message VALUES (?, ?, ?, ?, ?, ?, ?)", eachOf: messages)
        try database.rows.execute(
            "INSERT INTO session_part (message_id, session_id, ordinal, type, time_created, time_updated, data) VALUES (?, ?, ?, ?, ?, 1, ?)",
            eachOf: parts)
    }
}
