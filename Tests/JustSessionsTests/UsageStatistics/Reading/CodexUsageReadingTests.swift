import Foundation
import Testing

@testable import JustSessions

struct CodexUsageReadingTests {
    private let home: CodexThreadHome

    init() throws { home = try CodexThreadHome() }

    private func reading(of rollout: CodexThreadHome.Rollout, from position: UsageReadPosition? = nil) throws -> UsageReading {
        try UsageSource.fixture(.codex, file: rollout.file, provider: .codex).read(from: position)
    }

    @Test func aRecordIsCountedAndTheEventThatRepeatsItIsNot() throws {
        defer { home.remove() }
        let rollout = try home.startThread([
            .model("gpt-6.2-sol", effort: "high"), .user("Fix"),
            .usageRecord("resp_1", model: "gpt-6.2-sol", input: 1_000, cached: 600, cacheWrite: 100, output: 50),
            .tokenCount(total: 1_050, input: 1_000, cached: 600, output: 50),
        ])

        let reading = try reading(of: rollout)

        let response = try #require(reading.responses.first)
        #expect(reading.responses.count == 1)
        #expect(response.tokens == TokenCounts(uncachedInput: 300, cacheRead: 600, cacheWrite: 100, output: 50))
        #expect(reading.projectPath == home.projectPath)
    }

    @Test func aRolloutThatGoesOnAfterAnUpgradeCountsItsOlderEventsToo() throws {
        defer { home.remove() }
        let rollout = try home.startThread([
            .model("gpt-6-sol", effort: "high"), .tokenCount(total: 110, input: 100, cached: 0, output: 10),
            .tokenCount(total: 110, input: 100, cached: 0, output: 10), .tokenCount(total: 330, input: 200, cached: 100, output: 20),
            .usageRecord("resp_1", model: "gpt-6.2-sol", input: 300, output: 30),
            .tokenCount(total: 660, input: 300, cached: 0, output: 30),
        ])

        let responses = try reading(of: rollout).responses

        #expect(responses.map(\.tokens.total) == [110, 220, 330])
        #expect(responses.map(\.modelID) == ["gpt-6-sol", "gpt-6-sol", "gpt-6.2-sol"])
    }

    @Test func aForkThatRepeatsItsParentsEventsNamesTheSameResponses() throws {
        defer { home.remove() }
        let events = [
            CodexThreadLine.model("gpt-6-sol", effort: "high"), .tokenCount(total: 110, input: 100, cached: 0, output: 10),
        ]
        let parent = try reading(of: try home.startThread(events)).responses
        let fork = try reading(of: try home.startThread(events + [.tokenCount(total: 200, input: 80, cached: 0, output: 10)])).responses

        #expect(fork.map(\.key).prefix(1) == parent.map(\.key).prefix(1))
        #expect(fork.count == 2)
    }

    @Test func aResponseInFastModeIsCountedAsFast() throws {
        defer { home.remove() }
        let rollout = try home.startThread([
            .serviceTier("priority"), .usageRecord("resp_1", model: "gpt-6.2-sol", input: 300_000, output: 30),
            .serviceTier("default"), .usageRecord("resp_2", model: "gpt-6.2-sol", input: 10, output: 30),
        ])

        let conditions = try reading(of: rollout).responses.map(\.conditions)

        #expect(conditions.map(\.speed) == [.fast, .standard])
        #expect(conditions.map(\.promptSize) == [.over272K, .upTo100K])
    }

    @Test func readingGoesOnAfterCodexCompressesTheRolloutAndMakesItPlainAgain() throws {
        defer { home.remove() }
        let rollout = try home.startThread([
            .serviceTier("priority"), .usageRecord("resp_1", model: "gpt-6.2-sol", input: 100, output: 30),
        ])
        let first = try reading(of: rollout)
        let compressed = try home.compress(rollout)

        let whileCompressed = try reading(of: compressed, from: first.position)
        #expect(whileCompressed.responses.isEmpty)
        #expect(whileCompressed.position == first.position)

        let goneOn = try home.goOn(with: compressed, [.usageRecord("resp_2", model: "gpt-6.2-sol", input: 200, output: 30)])
        let second = try reading(of: goneOn, from: whileCompressed.position)

        #expect(second.responses.map(\.key) == [ResponseKey.key("codex", "resp_2")])
        #expect(second.responses.first?.conditions.speed == .fast)
    }
}

extension CodexThreadLine {
    static func usageRecord(
        _ responseID: String, model: String, input: Int, cached: Int = 0, cacheWrite: Int = 0, output: Int
    ) -> CodexThreadLine {
        CodexThreadLine(
            type: "token_usage_record",
            payload: #"{"response_id":"\#(responseID)","model":"\#(model)","usage":{"input_tokens":\#(input),"#
                + #""cached_input_tokens":\#(cached),"cache_write_input_tokens":\#(cacheWrite),"output_tokens":\#(output),"#
                + #""reasoning_output_tokens":0,"total_tokens":\#(input + output)}}"#)
    }

    static func tokenCount(total: Int, input: Int, cached: Int, output: Int) -> CodexThreadLine {
        CodexThreadLine(
            type: "event_msg",
            payload: #"{"type":"token_count","info":{"total_token_usage":{"total_tokens":\#(total)},"last_token_usage":"#
                + #"{"input_tokens":\#(input),"cached_input_tokens":\#(cached),"output_tokens":\#(output),"#
                + #""reasoning_output_tokens":0,"total_tokens":\#(input + output)}},"rate_limits":null}"#)
    }

    static func serviceTier(_ tier: String) -> CodexThreadLine {
        CodexThreadLine(
            type: "event_msg", payload: #"{"type":"thread_settings_applied","thread_settings":{"service_tier":"\#(tier)"}}"#)
    }
}
