enum UsageSourceReader {
    static func read(_ source: UsageSource, from position: UsageReadPosition?) throws -> UsageReading {
        switch source.format {
        case .claude: try readLog(source, from: position) { _ in ClaudeUsageLineParser() }
        case .codex: try readLog(source, from: position) { CodexUsageLineParser(continuing: $0) }
        case .pi: try readLog(source, from: position) { _ in PiUsageLineParser() }
        case .kiroV3: try readLog(source, from: position) { _ in KiroV3UsageLineParser() }
        case .kiroClassic:
            UsageReading(source: source, position: .startOver, responses: try KiroClassicUsageReader.responses(in: source))
        case .openCode: try OpenCodeUsageReader.read(source, from: position)
        case .antigravity: try AntigravityUsageReader.read(source, from: position)
        }
    }

    private static func readLog<Parser: UsageLineParser>(
        _ source: UsageSource, from position: UsageReadPosition?, parser: (CodexUsageContext?) -> Parser
    ) throws -> UsageReading {
        var logPosition: UsageLogPosition?
        if case .log(let saved) = position { logPosition = saved }
        let reading = try UsageLogReader.read(source.file, from: logPosition, parser: parser)
        return UsageReading(
            source: source, position: .log(reading.position), responses: reading.responses,
            projectPath: reading.position.codexContext?.projectPath)
    }
}
