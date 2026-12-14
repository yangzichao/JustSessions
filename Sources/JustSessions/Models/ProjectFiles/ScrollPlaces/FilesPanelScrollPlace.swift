import CoreGraphics

enum FilesPanelScrollPlace: Equatable {
    case markdownBlock(index: Int, offset: CGFloat)
    case character(index: Int, offset: CGFloat)
    case list(offset: CGFloat, shownFilePath: String?)
}
