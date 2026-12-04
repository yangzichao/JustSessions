import CoreGraphics
import Observation

@MainActor
@Observable
final class TabBarEdgeFade {
    struct Widths: Equatable {
        var leading: CGFloat = 0
        var trailing: CGFloat = 0
    }

    nonisolated static let maximumWidth = WorkspaceTabMetrics.horizontalInset

    private(set) var widths = Widths()

    func show(_ nextWidths: Widths) {
        if widths != nextWidths { widths = nextWidths }
    }

    nonisolated static func widths(tabsWidth: CGFloat, visibleBounds: CGRect) -> Widths {
        Widths(
            leading: width(fadingOut: visibleBounds.minX),
            trailing: width(fadingOut: tabsWidth - visibleBounds.maxX)
        )
    }

    private nonisolated static func width(fadingOut hiddenWidth: CGFloat) -> CGFloat {
        min(max(hiddenWidth, 0), maximumWidth).rounded()
    }
}
