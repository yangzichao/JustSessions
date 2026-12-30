import Foundation
import Testing

@testable import JustSessions

struct ClaudePlanLimitsReplyTests {
    private func answer(_ response: String) -> PlanLimitsAnswer? {
        ClaudePlanLimitsReply.answer(in: Data(#"{"type":"control_response","response":\#(response)}"#.utf8))
    }

    @Test func readsEachLimitOfThePlan() throws {
        let answer = answer(
            """
            {"subtype":"success","request_id":"plan-limits","response":{"rate_limits_available":true,"rate_limits":{"limits":[
            {"kind":"session","group":"session","percent":81,"resets_at":"2027-01-01T10:00:00+00:00","scope":null},
            {"kind":"weekly_scoped","group":"weekly","percent":4,"resets_at":null,"scope":{"model":{"display_name":"Fable","id":null},"surface":null}},
            {"kind":"monthly_all","group":"monthly","percent":5,"resets_at":null,"scope":null}]}}}
            """)

        #expect(
            answer
                == .limits(
                    PlanLimits(windows: [
                        .init(length: .hours(5), scope: nil, usedFraction: 0.81, resetsAt: Date(timeIntervalSince1970: 1_798_797_600)),
                        .init(length: .week, scope: "Fable", usedFraction: 0.04, resetsAt: nil),
                        .init(length: .named("monthly"), scope: nil, usedFraction: 0.05, resetsAt: nil),
                    ])))
    }

    @Test func aSignedOutCLIOrAnAPIKeyHasNoPlanLimits() {
        let response = #"{"subtype":"success","request_id":"plan-limits","response":{"rate_limits_available":false,"rate_limits":null}}"#
        #expect(answer(response) == .noPlanLimits)
    }

    @Test func aPlanWhoseLimitsCouldNotBeReadIsNoAnswer() {
        let response = #"{"subtype":"success","request_id":"plan-limits","response":{"rate_limits_available":true,"rate_limits":null}}"#
        #expect(answer(response) == .noAnswer)
    }

    @Test func aVersionThatDoesNotKnowTheRequestHasNoPlanLimits() {
        #expect(answer(#"{"subtype":"error","request_id":"plan-limits","error_code":"unsupported_request"}"#) == .noPlanLimits)
        #expect(answer(#"{"subtype":"error","request_id":"plan-limits","error":"Network"}"#) == .noAnswer)
    }

    @Test func otherLinesAreNotTheAnswer() {
        #expect(ClaudePlanLimitsReply.answer(in: Data(#"{"type":"system","subtype":"init"}"#.utf8)) == nil)
        #expect(answer(#"{"subtype":"success","request_id":"another","response":{}}"#) == nil)
        #expect(ClaudePlanLimitsReply.answer(in: Data("not JSON".utf8)) == nil)
    }
}
