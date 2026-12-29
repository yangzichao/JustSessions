import Foundation
import Testing

@testable import JustSessions

struct ClaudeCodePriceFileTests {
    private let folder: URL
    private let priceFile: ClaudeCodePriceFile

    init() throws {
        folder = try makeTemporaryDirectory()
        priceFile = ClaudeCodePriceFile(file: folder.appendingPathComponent(".claude.json"))
    }

    private func write(_ models: String, checkedAt: Date = .now) throws {
        let milliseconds = Int64(checkedAt.timeIntervalSince1970 * 1_000)
        let state = """
            {"numStartups": 3, "additionalModelOptionsAnsweredAt": \(milliseconds), "additionalModelCostsCache": {\(models)}}
            """
        try Data(state.utf8).write(to: priceFile.file)
    }

    private func price(of model: String) throws -> ModelPrice? {
        try #require(priceFile.priceList()).price(ofModelNamed: model)
    }

    private static let base = """
        "inputTokens": 3, "outputTokens": 12, "promptCacheWriteTokens": 4, "promptCacheWrite1hTokens": 7, \
        "promptCacheReadTokens": 0.5, "webSearchRequests": 0.02
        """

    @Test func everyPriceOfAModelIsRead() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try write(
            """
            "claude-new-9-20270101": {\(Self.base), "fast": {"inputTokens": 9, "outputTokens": 36}, \
            "longPrompt": {"abovePromptTokens": 200000, "inputTokens": 6, "outputTokens": 18}}
            """)

        #expect(
            try price(of: "claude-new-9")
                == ModelPrice(
                    uncachedInput: 3, cacheRead: 0.5, cacheWrite: 4, longLivedCacheWrite: 7, output: 12,
                    longContext: .init(startsAbove: .upTo200K, promptMultiplier: 2, outputMultiplier: 1.5), fastMultiplier: 3,
                    usOnlyMultiplier: 1.1, webSearch: 0.02))
    }

    @Test func whatTheListLeavesOutComesFromTheBundledPrice() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try write(#""claude-opus-5-6": {\#(Self.base)}, "claude-haiku-4-5": {\#(Self.base)}"#)
        let bundled = ModelPriceList.bundled

        #expect(try price(of: "claude-opus-5-6")?.fastMultiplier == bundled.price(ofModelNamed: "claude-opus-5-6")?.fastMultiplier)
        #expect(try price(of: "claude-haiku-4-5")?.usOnlyMultiplier == 1)
    }

    @Test func aModelWithoutEveryPriceOrFromAnotherProviderIsSkipped() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try write(
            """
            "claude-new-9": {\(Self.base)}, "claude-partial-9": {"inputTokens": 3, "outputTokens": 12}, \
            "claude-free-9": {"inputTokens": 0, "outputTokens": 0}, "gpt-5.5": {\(Self.base)}
            """)

        #expect(try #require(priceFile.priceList()).prices.keys.sorted() == ["claude-new-9"])
    }

    @Test(arguments: ["", "{", "{}", #"{"additionalModelCostsCache": {"claude-new-9": {}}, "additionalModelOptionsAnsweredAt": 1}"#])
    func aFileWithoutPricesHasNoList(contents: String) throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(priceFile.priceList() == nil)

        try Data(contents.utf8).write(to: priceFile.file)

        #expect(priceFile.priceList() == nil)
    }

    @Test func theFileIsInTheConfigurationFolderOrElseTheHomeFolder() {
        #expect(ClaudeCodePriceFile.standard(environment: [:], homeDirectory: "/Users/a").file.path == "/Users/a/.claude.json")
        #expect(
            ClaudeCodePriceFile.standard(environment: ["CLAUDE_CONFIG_DIR": "/tmp/claude"], homeDirectory: "/Users/a").file.path
                == "/tmp/claude/.claude.json")
    }

    @MainActor
    @Test(arguments: [(TimeInterval(86_400), 12.0), (-86_400, 20)])
    func theNewerListDecidesTheCostInStatistics(secondsAfterTheBundledList: TimeInterval, cost: Double) async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let bundled = ModelPriceList.bundled
        try #require(bundled.price(ofModelNamed: "claude-opus-5-6")?.output == 20)
        try write(#""claude-opus-5-6": {\#(Self.base)}"#, checkedAt: bundled.checkedAt + secondsAfterTheBundledList)
        let temporary = try TemporaryUsageLedger()
        defer { temporary.remove() }
        try await temporary.record([.fixture("a", output: 1_000_000)], for: "session")
        let service = UsageStatisticsService(ledger: temporary.ledger, claudeCodePriceFile: priceFile)

        #expect(await service.summary(of: .allTime, by: .cost)?.total.costInUSD == cost)
    }
}
