import Foundation

enum ProjectFilePreviewContent: Equatable, Sendable {
    case markdown(PreparedTranscriptMarkdown, isTruncated: Bool)
    case text(String, isTruncated: Bool)
    case quickLook(URL)
    case tooLargeToCopy(byteCount: Int64)

    static let textByteLimit = 1_048_576
    static let remoteQuickLookByteLimit = 20_971_520

    var isTruncated: Bool {
        switch self {
        case .markdown(_, let isTruncated), .text(_, let isTruncated): isTruncated
        case .quickLook, .tooLargeToCopy: false
        }
    }
}
