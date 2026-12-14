import CoreGraphics

@MainActor
enum FilesPanelHeaderIconMetrics {
    static var size: CGFloat { InterfaceScale.points(24) }

    static var trailingInsetBelowTitleBarButton: CGFloat {
        FilesPanelToggleButton.trailingInset + FilesPanelToggleButton.width / 2 - size / 2
    }
}
