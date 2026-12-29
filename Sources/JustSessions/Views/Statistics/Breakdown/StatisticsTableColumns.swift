import CoreGraphics

@MainActor
enum StatisticsTableColumns {
    static var share: CGFloat { InterfaceScale.points(90) }
    static var tokens: CGFloat { InterfaceScale.points(80) }
    static var cost: CGFloat { InterfaceScale.points(90) }
    static let spacing: CGFloat = 12
    static let horizontalPadding: CGFloat = 12
}
