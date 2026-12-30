import Foundation
import Testing

@testable import JustSessions

struct AntigravityPlanLimitsReplyTests {
    @Test func turnsWhatRemainsIntoWhatWasUsed() {
        let output = """
            {"status":"SUCCESS","command":{"name":"usage","data":{"groups":[{"name":"Gemini Models","buckets":[
            {"id":"a","window":"5h","remaining_fraction":0.25,"reset_time":"2027-01-01T10:00:00Z"},
            {"id":"b","window":"weekly","remaining_fraction":1},
            {"id":"c","window":"fortnight","remaining_fraction":0.5}]}]}}}
            """

        #expect(
            AntigravityPlanLimitsReply.answer(in: output)
                == .limits(
                    PlanLimits(windows: [
                        .init(
                            length: .hours(5), scope: "Gemini Models", usedFraction: 0.75,
                            resetsAt: Date(timeIntervalSince1970: 1_798_797_600)),
                        .init(length: .week, scope: "Gemini Models", usedFraction: 0, resetsAt: nil),
                        .init(length: .named("fortnight"), scope: "Gemini Models", usedFraction: 0.5, resetsAt: nil),
                    ])))
    }

    @Test func aSignedOutCLIHasNoPlanLimitsButAnotherErrorIsNoAnswer() {
        let signedOut = "Error: Please sign in to view account usage. Launch the CLI without arguments to sign in.\n"
        #expect(AntigravityPlanLimitsReply.answer(in: signedOut) == .noPlanLimits)
        #expect(AntigravityPlanLimitsReply.answer(in: "Error: connection refused\n") == .noAnswer)
    }
}
