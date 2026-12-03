import Foundation

enum ProjectFilePreviewContent: Equatable, Sendable {
    case markdown(PreparedTranscriptMarkdown, source: String, isTruncated: Bool)
    case text(String, isTruncated: Bool)
    case code(ProjectFileCode, isTruncated: Bool)
    case image(URL)
    case media(ProjectFileMedia)
    case quickLook(URL)
    case tooLargeToCopy(byteCount: Int64)

    static let textByteLimit = 1_048_576
    static let remoteCopyByteLimit = 20_971_520

    var isTruncated: Bool {
        switch self {
        case .markdown(_, _, let isTruncated), .text(_, let isTruncated), .code(_, let isTruncated): isTruncated
        case .image, .media, .quickLook, .tooLargeToCopy: false
        }
    }

    var isText: Bool {
        switch self {
        case .markdown, .text, .code: true
        case .image, .media, .quickLook, .tooLargeToCopy: false
        }
    }

    var wholeFileURL: URL? {
        switch self {
        case .image(let fileURL), .quickLook(let fileURL): fileURL
        case .media(let media): media.fileURL
        case .markdown, .text, .code, .tooLargeToCopy: nil
        }
    }
}
