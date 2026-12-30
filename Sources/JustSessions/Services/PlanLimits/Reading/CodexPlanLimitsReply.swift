import Foundation

/// Codex's reply to `account/rateLimits/read` of `codex app-server`, checked with 0.180.0-alpha.5.1.
enum CodexPlanLimitsReply {
    private static let limitsRequestID: Int64 = 2
    private static let planLimitID = "codex"

    static let arguments = ["app-server"]

    static let requests = [
        #"{"id":1,"method":"initialize","params":{"clientInfo":{"name":"JustSessions","version":"1"}}}"#,
        #"{"method":"initialized"}"#,
        #"{"id":\#(limitsRequestID),"method":"account/rateLimits/read"}"#,
    ]

    static func answer(in line: Data) -> PlanLimitsAnswer? {
        JSONDocumentParser.withRoot(of: line) { message -> PlanLimitsAnswer? in
            guard message["id"]?.integer == limitsRequestID, message["method"] == nil else { return nil }
            guard let result = message["result"] else {
                let isSignedInToAPlan = message["error"]?["message"]?.string?.contains("authentication required") != true
                return isSignedInToAPlan ? .noAnswer : .noPlanLimits
            }
            return PlanLimitsAnswer(windows: windows(in: result))
        } ?? nil
    }

    private static func windows(in result: BorrowedJSONValue) -> [PlanLimits.Window] {
        guard let limitsByID = result["rateLimitsByLimitId"], limitsByID.isObject else {
            return result["rateLimits"].map { windows(of: $0, scope: nil) } ?? []
        }
        let otherLimitIDs = limitsByID.keys.filter { $0 != planLimitID }.sorted()
        return ([planLimitID] + otherLimitIDs).flatMap { limitID in
            limitsByID[limitID].map { limit in
                windows(of: limit, scope: limitID == planLimitID ? nil : limit["limitName"]?.string ?? limitID)
            } ?? []
        }
    }

    private static func windows(of limit: BorrowedJSONValue, scope: String?) -> [PlanLimits.Window] {
        ["primary", "secondary"].compactMap { limit[$0] }.compactMap { window in
            guard let length = window["windowDurationMins"]?.integer.flatMap(PlanLimits.Length.init(minutes:)),
                let percent = window["usedPercent"]?.number
            else { return nil }
            return PlanLimits.Window(
                length: length, scope: scope, usedFraction: percent / 100,
                resetsAt: window["resetsAt"]?.number.map(Date.init(timeIntervalSince1970:)))
        }
    }
}
