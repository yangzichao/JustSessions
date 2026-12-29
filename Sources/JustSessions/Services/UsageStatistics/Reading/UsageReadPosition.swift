/// Where the next reading of a source starts.
enum UsageReadPosition: Codable, Equatable, Sendable {
    case log(UsageLogPosition)
    case databaseRow(Int64)
    case startOver
}

struct UsageLogPosition: Codable, Equatable, Sendable {
    let byteOffset: Int64
    /// Of the bytes just before the offset. While they are the same, the file has only grown: its path, inode, and
    /// compression may all have changed.
    let precedingByteCount: Int
    let precedingChecksum: UInt32
    let codexContext: CodexUsageContext?
}

struct CodexUsageContext: Codable, Equatable, Sendable {
    var modelID: String?
    var speed: UsagePricingConditions.Speed = .standard
    var hasUsageRecords = false
    var countedTotal: [Int64]?
    var projectPath: String?
}

extension UsagePricingConditions.Speed: Codable {}
