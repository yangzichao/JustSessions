import Foundation

/// Claude Code's reply to the `get_usage` control request of `--input-format stream-json`, checked with 2.1.358.
enum ClaudePlanLimitsReply {
    private static let requestID = "plan-limits"

    static let arguments = [
        "-p", "--input-format", "stream-json", "--output-format", "stream-json", "--verbose",
        "--no-session-persistence", "--strict-mcp-config", "--settings", #"{"disableAllHooks":true}"#,
    ]

    static let requests = [
        #"{"type":"control_request","request_id":"\#(requestID)","request":{"subtype":"get_usage","skip_behaviors":true}}"#
    ]

    static func answer(in line: Data) -> PlanLimitsAnswer? {
        JSONDocumentParser.withRoot(of: line) { message -> PlanLimitsAnswer? in
            guard message["type"]?.string == "control_response", let response = message["response"],
                response["request_id"]?.string == requestID
            else { return nil }
            guard response["subtype"]?.string == "success" else {
                return response["error_code"]?.string == "unsupported_request" ? .noPlanLimits : .noAnswer
            }
            let usage = response["response"]
            guard usage?["rate_limits_available"]?.isTrue == true else { return .noPlanLimits }
            guard let limits = usage?["rate_limits"]?["limits"]?.elements else { return .noAnswer }
            return PlanLimitsAnswer(windows: limits.compactMap(window))
        } ?? nil
    }

    private static func window(_ limit: BorrowedJSONValue) -> PlanLimits.Window? {
        guard let length = limit["group"]?.string.map(length), let percent = limit["percent"]?.number else { return nil }
        let scope = limit["scope"]
        return PlanLimits.Window(
            length: length,
            scope: scope?["model"]?["display_name"]?.string ?? scope?["surface"]?["display_name"]?.string,
            usedFraction: percent / 100,
            resetsAt: limit["resets_at"]?.string.flatMap(ISO8601TimestampParser.shared.date))
    }

    private static func length(ofGroup group: String) -> PlanLimits.Length {
        switch group {
        case "session": .hours(5)
        case "weekly": .week
        default: .named(group)
        }
    }
}
