import Foundation
import Testing

@testable import JustSessions

struct CodexPlanLimitsReplyTests {
    private func answer(_ line: String) -> PlanLimitsAnswer? {
        CodexPlanLimitsReply.answer(in: Data(line.utf8))
    }

    @Test func readsThePlansLimitsBeforeThoseOfOneModel() {
        let answer = answer(
            """
            {"id":2,"result":{"rateLimits":{},"rateLimitsByLimitId":{
            "a_model":{"limitName":"A model","primary":{"usedPercent":1,"windowDurationMins":1440,"resetsAt":null},"secondary":null},
            "codex":{"limitName":null,"primary":{"usedPercent":21,"windowDurationMins":300,"resetsAt":1798663423},
            "secondary":{"usedPercent":100,"windowDurationMins":10080,"resetsAt":1799214515}}}}}
            """)

        #expect(
            answer
                == .limits(
                    PlanLimits(windows: [
                        .init(length: .hours(5), scope: nil, usedFraction: 0.21, resetsAt: Date(timeIntervalSince1970: 1_798_663_423)),
                        .init(length: .week, scope: nil, usedFraction: 1, resetsAt: Date(timeIntervalSince1970: 1_799_214_515)),
                        .init(length: .days(1), scope: "A model", usedFraction: 0.01, resetsAt: nil),
                    ])))
    }

    @Test func readsTheSingleLimitWhenLimitsAreNotListedByID() {
        let answer = answer(
            #"{"id":2,"result":{"rateLimitsByLimitId":null,"rateLimits":{"primary":{"usedPercent":50,"windowDurationMins":300,"resetsAt":null}}}}"#
        )
        #expect(answer == .limits(PlanLimits(windows: [.init(length: .hours(5), scope: nil, usedFraction: 0.5, resetsAt: nil)])))
    }

    @Test func aSignedOutCLIHasNoPlanLimitsButAnotherErrorIsNoAnswer() {
        #expect(
            answer(#"{"id":2,"error":{"code":-32600,"message":"codex account authentication required to read rate limits"}}"#)
                == .noPlanLimits)
        #expect(answer(#"{"id":2,"error":{"code":-32603,"message":"failed to fetch codex rate limits"}}"#) == .noAnswer)
    }

    @Test func otherMessagesAreNotTheAnswer() {
        #expect(answer(#"{"id":1,"result":{"userAgent":"codex"}}"#) == nil)
        #expect(answer(#"{"id":2,"method":"item/tool/requestUserInput","params":{}}"#) == nil)
        #expect(answer(#"{"method":"remoteControl/status/changed","params":{}}"#) == nil)
    }
}
