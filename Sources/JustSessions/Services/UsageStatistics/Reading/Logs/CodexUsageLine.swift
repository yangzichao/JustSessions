/// What a rollout's line adds, told from its start, so that the messages and tool outputs that make up most of a rollout
/// need no JSON parsing: `{"timestamp":…,"type":"…","payload":{"type":"…"`, with an `ordinal` before the type in newer ones.
enum CodexUsageLine {
    case sessionStart
    case turnContext
    case threadSettings
    case usageRecord
    case tokenCount
    case other

    private static let headByteCount = 512

    init(_ line: UnsafeRawBufferPointer) {
        self = .other
        var rest = line.prefix(Self.headByteCount)
        guard rest.skip("{\"timestamp\":"), rest.skipUnnested(to: ",\"type\":\""), let type = rest.takePlainString() else { return }
        if type.elementsEqual("token_usage_record".utf8) {
            self = .usageRecord
        } else if type.elementsEqual("turn_context".utf8) {
            self = .turnContext
        } else if type.elementsEqual("session_meta".utf8) {
            self = .sessionStart
        } else if type.elementsEqual("event_msg".utf8), rest.skip(",\"payload\":{\"type\":\""), let event = rest.takePlainString() {
            if event.elementsEqual("token_count".utf8) {
                self = .tokenCount
            } else if event.elementsEqual("thread_settings_applied".utf8) {
                self = .threadSettings
            }
        }
    }
}
