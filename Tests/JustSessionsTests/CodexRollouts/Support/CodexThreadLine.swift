import Foundation

struct CodexThreadLine {
    let type: String
    let payload: String

    static func user(_ text: String) -> CodexThreadLine {
        message(role: "user", content: #"{"type":"input_text","text":"\#(text)"}"#)
    }

    static func userWithImage(_ text: String) -> CodexThreadLine {
        message(
            role: "user",
            content: #"{"type":"input_text","text":"\#(text)"},"#
                + #"{"type":"input_image","image_url":"data:image/png;base64,\#(SampleTranscriptImage.base64)"}"#)
    }

    static func assistant(_ text: String) -> CodexThreadLine {
        message(role: "assistant", content: #"{"type":"output_text","text":"\#(text)"}"#)
    }

    static func toolCall(_ command: String) -> CodexThreadLine {
        CodexThreadLine(
            type: "response_item",
            payload: #"{"type":"function_call","name":"shell","arguments":"{\"command\":[\"bash\",\"-lc\",\"\#(command)\"]}"}"#)
    }

    static func model(_ id: String, effort: String) -> CodexThreadLine {
        CodexThreadLine(type: "turn_context", payload: #"{"model":"\#(id)","effort":"\#(effort)","cwd":"/tmp"}"#)
    }

    static func event(_ type: String) -> CodexThreadLine {
        CodexThreadLine(type: "event_msg", payload: #"{"type":"\#(type)","turn_id":"turn"}"#)
    }

    func text(ordinal: Int) -> String {
        #"{"timestamp":"2026-12-01T10:00:00.000Z","ordinal":\#(ordinal),"type":"\#(type)","payload":\#(payload)}"# + "\n"
    }

    private static func message(role: String, content: String) -> CodexThreadLine {
        CodexThreadLine(type: "response_item", payload: #"{"type":"message","role":"\#(role)","content":[\#(content)]}"#)
    }
}
