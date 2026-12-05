import CoreGraphics

enum HelpTagMetrics {
    static let showDelay: Duration = .milliseconds(AppToolTipDelay.milliseconds)
    @MainActor static var maximumWidth: CGFloat { InterfaceScale.points(260) }
    static let gapFromAnchor: CGFloat = 4
    static let windowMargin: CGFloat = 8
}
