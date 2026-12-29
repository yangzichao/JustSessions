protocol UsageLineParser {
    /// What later lines need from earlier ones.
    var codexContext: CodexUsageContext? { get }

    mutating func read(_ line: UnsafeRawBufferPointer, into collector: inout ResponseUsageCollector)
}

extension UsageLineParser {
    var codexContext: CodexUsageContext? { nil }
}
