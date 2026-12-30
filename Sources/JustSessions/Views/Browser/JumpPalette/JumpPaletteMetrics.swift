import CoreGraphics

@MainActor
enum JumpPaletteMetrics {
    static var width: CGFloat { InterfaceScale.points(600) }
    static var height: CGFloat { InterfaceScale.points(460) }
    static var rowHeight: CGFloat { InterfaceScale.points(30) }
    static var sectionHeaderHeight: CGFloat { InterfaceScale.points(26) }
    static var greatestListHeight: CGFloat { InterfaceScale.points(372) }
    static let listPadding: CGFloat = 6
    static let distanceFromWindowTop: CGFloat = 80
    static let leastMarginInWindow: CGFloat = 20
}
