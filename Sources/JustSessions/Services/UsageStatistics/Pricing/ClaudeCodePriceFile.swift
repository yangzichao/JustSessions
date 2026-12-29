import Foundation

/// The prices Claude Code keeps for its own use in `.claude.json`, in US dollars for a million tokens.
struct ClaudeCodePriceFile: Sendable {
    let file: URL

    static func standard(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        homeDirectory: String = NSHomeDirectory()
    ) -> ClaudeCodePriceFile {
        let folder = environment["CLAUDE_CONFIG_DIR"] ?? homeDirectory
        return ClaudeCodePriceFile(file: URL(fileURLWithPath: folder).appendingPathComponent(".claude.json"))
    }

    func priceList() -> ModelPriceList? {
        guard let json = try? Data(contentsOf: file) else { return nil }
        return JSONDocumentParser.withRoot(of: json, Self.priceList) ?? nil
    }

    private static func priceList(in state: BorrowedJSONValue) -> ModelPriceList? {
        guard let listedModels = state["additionalModelCostsCache"],
            let checkedAtMilliseconds = state["additionalModelOptionsAnsweredAt"]?.number
        else { return nil }
        var prices: [String: ModelPrice] = [:]
        for modelID in listedModels.keys {
            let name = UsageModelName.canonical(modelID)
            guard name.hasPrefix("claude-"), let price = listedModels[modelID].flatMap({ price($0, ofModelNamed: name) }) else { continue }
            prices[name] = price
        }
        guard !prices.isEmpty else { return nil }
        return ModelPriceList(checkedAt: Date(timeIntervalSince1970: checkedAtMilliseconds / 1_000), prices: prices)
    }

    /// The list says nothing about US-only inference and leaves out fast mode for some models that have it.
    private static func price(_ listed: BorrowedJSONValue, ofModelNamed name: String) -> ModelPrice? {
        guard let input = listed["inputTokens"]?.number, input > 0,
            let output = listed["outputTokens"]?.number, output > 0,
            let cacheRead = listed["promptCacheReadTokens"]?.number,
            let cacheWrite = listed["promptCacheWriteTokens"]?.number,
            let longLivedCacheWrite = listed["promptCacheWrite1hTokens"]?.number
        else { return nil }
        let bundled = ModelPriceList.bundled.price(ofModelNamed: name)
        return ModelPrice(
            uncachedInput: input, cacheRead: cacheRead, cacheWrite: cacheWrite, longLivedCacheWrite: longLivedCacheWrite, output: output,
            longContext: listed["longPrompt"].flatMap { longContext($0, input: input, output: output) },
            fastMultiplier: listed["fast"]?["inputTokens"]?.number.map { $0 / input } ?? bundled?.fastMultiplier ?? 1,
            usOnlyMultiplier: bundled?.usOnlyMultiplier ?? ClaudeModelPrices.usOnlyMultiplier,
            webSearch: listed["webSearchRequests"]?.number ?? ClaudeModelPrices.webSearch)
    }

    private static func longContext(_ listed: BorrowedJSONValue, input: Double, output: Double) -> ModelPrice.LongContext? {
        guard let promptSize = listed["abovePromptTokens"]?.integer, let longInput = listed["inputTokens"]?.number,
            let longOutput = listed["outputTokens"]?.number
        else { return nil }
        return ModelPrice.LongContext(
            startsAbove: UsagePricingConditions.PromptSize(tokenCount: promptSize), promptMultiplier: longInput / input,
            outputMultiplier: longOutput / output)
    }
}
