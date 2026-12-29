struct UsageReading: Sendable {
    let source: UsageSource
    let position: UsageReadPosition
    let responses: [ResponseUsage]
    var projectPath: String?
}
