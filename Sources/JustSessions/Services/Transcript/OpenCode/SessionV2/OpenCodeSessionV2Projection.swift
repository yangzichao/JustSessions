import Foundation

/// What a preview reads of OpenCode 2's `session_message` and `session_part` rows. Data leaves out what a preview never
/// shows and what can run to megabytes: an attachment's bytes, a tool's output and metadata, a compaction's summary,
/// and a shell command's output. Malformed data reads as NULL instead of failing the query.
enum OpenCodeSessionV2Projection {
    static let shownMessageTypes = "type IN ('user', 'assistant', 'compaction', 'shell')"
    static let shownPartTypes = "type IN ('text', 'tool')"

    /// An assistant message OpenCode 2 migrated from 1.x keeps its text and tool calls inline in `content`; a newer one
    /// keeps them in `session_part`. `json()` marks each rebuilt array and element as JSON: SQLite 3.54.1 turns a
    /// subquery's array into a string inside `json_set`, and 3.45.1 turns `json_each` values into strings inside
    /// `json_group_array`.
    static let messageData = """
        CASE WHEN json_valid(data) THEN
            CASE type
                WHEN 'user' THEN json_set(json_remove(data, '$.metadata'), '$.files',
                    json((SELECT json_group_array(json(json_remove(value, '$.data'))) FROM json_each(data, '$.files'))))
                WHEN 'assistant' THEN json_set(json_remove(data, '$.metadata', '$.snapshot', '$.native'), '$.content',
                    json((SELECT json_group_array(json(\(shownContent("value")))) FROM json_each(data, '$.content')
                        WHERE json_extract(value, '$.type') IN ('text', 'tool'))))
                WHEN 'compaction' THEN json_remove(data, '$.metadata', '$.summary', '$.native')
                WHEN 'shell' THEN json_remove(data, '$.metadata', '$.output')
            END
        END
        """

    static let partData = "CASE WHEN json_valid(data) THEN \(shownContent("data")) END"

    private static func shownContent(_ json: String) -> String {
        """
        CASE json_extract(\(json), '$.type')
            WHEN 'tool' THEN json_remove(\(json), '$.state.content', '$.state.metadata', '$.state.error', '$.native')
            ELSE json_remove(\(json), '$.native')
        END
        """
    }
}
