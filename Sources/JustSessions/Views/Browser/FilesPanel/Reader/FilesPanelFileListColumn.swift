import CoreGraphics

@MainActor
enum FilesPanelFileListColumn {
    static var defaultWidth: CGFloat { InterfaceScale.points(220) }
    static var minimumWidth: CGFloat { InterfaceScale.points(160) }
    static var minimumFileWidth: CGFloat { InterfaceScale.points(320) }
    static let dividerWidth: CGFloat = 1

    static func fits(inReaderWidth readerWidth: CGFloat) -> Bool {
        readerWidth - dividerWidth - minimumWidth >= minimumFileWidth
    }

    static func width(saved savedWidth: CGFloat, inReaderWidth readerWidth: CGFloat) -> CGFloat {
        min(max(savedWidth.rounded(), minimumWidth), maximumWidth(inReaderWidth: readerWidth))
    }

    static func maximumWidth(inReaderWidth readerWidth: CGFloat) -> CGFloat {
        max(minimumWidth, readerWidth - dividerWidth - minimumFileWidth)
    }
}
