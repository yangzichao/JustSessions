import Foundation

enum OpenCodeAttachmentLabel {
    static func label(mime: String?, fileName: String?) -> String {
        if mime?.hasPrefix("image/") == true { return "[Image]" }
        let fileName = fileName.flatMap { $0.contains { !$0.isWhitespace } ? $0 : nil }
        return fileName.map { "[File: \($0)]" } ?? "[File]"
    }
}
