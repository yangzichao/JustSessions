import AppKit

enum ProjectFileDiffLineKind: Int {
    case hunk
    case added
    case removed

    static let attributeKey = NSAttributedString.Key("JustSessionsProjectFileDiffLineKind")

    var backgroundColor: NSColor {
        switch self {
        case .hunk: NSColor.systemBlue.withAlphaComponent(0.08)
        case .added: NSColor.systemGreen.withAlphaComponent(0.16)
        case .removed: NSColor.systemRed.withAlphaComponent(0.16)
        }
    }
}
