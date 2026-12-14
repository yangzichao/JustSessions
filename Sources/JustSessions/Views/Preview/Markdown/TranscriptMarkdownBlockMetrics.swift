import CoreGraphics

enum TranscriptMarkdownBlockMetrics {
    static let spacing: CGFloat = 12

    static func headingFontSize(_ level: Int, readingFontSize: CGFloat) -> CGFloat {
        readingFontSize + (level == 1 ? 9 : level == 2 ? 5 : 2)
    }
}
