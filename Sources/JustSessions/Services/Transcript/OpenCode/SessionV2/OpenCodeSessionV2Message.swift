import Foundation

struct OpenCodeSessionV2Message {
    let type: String
    let timestamp: Date
    let data: [String: Any]
    /// An assistant message's text and tool calls: its `session_part` rows, then any content kept inline, as OpenCode
    /// itself reads them.
    let content: [[String: Any]]
}
