import Foundation
import Testing
import os

@testable import JustSessions

struct ConnectionRaceTests {
    private struct AttemptFailed: Error {}
    private struct Refused: DecisiveConnectionError {}

    @Test func firstSuccessfulCandidateWinsEvenWhenEarlierOnesFail() async throws {
        let winner = try await ConnectionRace.firstSuccess(
            among: ["lan", "tailscale", "vpn"], stagger: .milliseconds(10),
            attempt: { candidate in
                if candidate == "lan" { throw AttemptFailed() }
                if candidate == "vpn" { try await Task.sleep(for: .seconds(5)) }
                return "channel-\(candidate)"
            },
            discardLateWinner: { _ in })
        #expect(winner.candidate == "tailscale")
        #expect(winner.value == "channel-tailscale")
    }

    @Test func failsWhenEveryCandidateFails() async {
        await #expect(throws: ConnectionRace.RaceError.allCandidatesFailed) {
            try await ConnectionRace.firstSuccess(
                among: ["lan", "tailscale"], stagger: .milliseconds(1), attempt: { _ -> String in throw AttemptFailed() },
                discardLateWinner: { _ in })
        }
    }

    @Test func failsWithoutCandidates() async {
        await #expect(throws: ConnectionRace.RaceError.noCandidates) {
            try await ConnectionRace.firstSuccess(
                among: [String](), stagger: .milliseconds(1), attempt: { _ in "never" }, discardLateWinner: { _ in })
        }
    }

    @Test func decisiveErrorEndsTheRace() async {
        await #expect(throws: Refused.self) {
            try await ConnectionRace.firstSuccess(
                among: ["lan", "tailscale"], stagger: .milliseconds(1),
                attempt: { candidate -> String in
                    if candidate == "lan" { throw Refused() }
                    try await Task.sleep(for: .seconds(5))
                    return "late"
                }, discardLateWinner: { _ in })
        }
    }

    @Test func laterCandidatesWaitForTheirStagger() async throws {
        let startedCandidates = OSAllocatedUnfairLock<[String]>(initialState: [])
        _ = try await ConnectionRace.firstSuccess(
            among: ["lan", "tailscale"], stagger: .milliseconds(300),
            attempt: { candidate in
                startedCandidates.withLock { $0.append(candidate) }
                return candidate
            }, discardLateWinner: { _ in })
        #expect(startedCandidates.withLock { $0 } == ["lan"])
    }
}
