import CoreGraphics
import SwiftUI

typealias TabHoverCardController = HoverCardController<TabHoverCardTarget, CGRect>

extension EnvironmentValues {
    @Entry var tabHoverCards: TabHoverCardController? = nil
}

extension HoverCardController where Target == TabHoverCardTarget, Anchor == CGRect {
    func pointerEntered(_ target: TabHoverCardTarget, tabWidth: CGFloat) {
        pointerEntered(target, showDelay: TabHoverCardDelay.beforeShowing(tabWidth: tabWidth))
    }
}
