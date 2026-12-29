import Foundation

/// A file, or a session in a database, that usage is read from. Its key names what is in it rather than its path: Claude
/// Code moves a session's file with `/cd`, and Codex compresses and archives rollouts.
struct UsageSource: Sendable {
    enum Format: Sendable {
        case claude
        case codex
        case pi
        case kiroClassic
        case kiroV3
        case openCode
        case antigravity
    }

    let key: String
    let session: UsageSession
    let sessionID: String
    let format: Format
    let file: URL
    let version: UsageSourceVersion
    let createdAt: Date
}

/// Changes whenever the source does.
struct UsageSourceVersion: Equatable, Sendable {
    let byteCount: Int64
    let modifiedAt: Double
}

extension UsageSourceVersion {
    init(_ status: FileStatus) {
        self.init(byteCount: Int64(clamping: status.byteCount), modifiedAt: status.modificationDate.timeIntervalSince1970)
    }

    func including(_ other: UsageSourceVersion) -> UsageSourceVersion {
        UsageSourceVersion(byteCount: byteCount + other.byteCount, modifiedAt: max(modifiedAt, other.modifiedAt))
    }
}
