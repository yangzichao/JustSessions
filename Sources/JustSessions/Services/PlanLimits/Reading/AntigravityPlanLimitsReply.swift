import Foundation

/// What `agy usage --json` prints, checked with 1.6.5.
enum AntigravityPlanLimitsReply {
    static let arguments = ["usage", "--json"]

    static func answer(in output: String) -> PlanLimitsAnswer {
        let answer = JSONDocumentParser.withRoot(of: Data(output.utf8)) { reply -> PlanLimitsAnswer? in
            guard let groups = reply["command"]?["data"]?["groups"]?.elements else { return nil }
            let allWindows = groups.flatMap { group in
                (group["buckets"]?.elements ?? []).compactMap { window($0, scope: group["name"]?.string) }
            }
            return PlanLimitsAnswer(windows: allWindows)
        }
        if let answer = answer ?? nil { return answer }
        return output.contains("sign in") ? .noPlanLimits : .noAnswer
    }

    private static func window(_ bucket: BorrowedJSONValue, scope: String?) -> PlanLimits.Window? {
        guard let name = bucket["window"]?.string, let remainingFraction = bucket["remaining_fraction"]?.number else { return nil }
        return PlanLimits.Window(
            length: length(ofWindowNamed: name), scope: scope, usedFraction: 1 - remainingFraction,
            resetsAt: bucket["reset_time"]?.string.flatMap(ISO8601TimestampParser.shared.date))
    }

    private static func length(ofWindowNamed name: String) -> PlanLimits.Length {
        if name == "weekly" { return .week }
        if name.hasSuffix("h"), let hours = Int(name.dropLast()) { return .hours(hours) }
        return .named(name)
    }
}
