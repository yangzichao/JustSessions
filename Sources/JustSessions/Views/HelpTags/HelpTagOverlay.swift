import SwiftUI

struct HelpTagOverlay: View {
    @ObservedObject var controller: HelpTagController

    var body: some View {
        GeometryReader { geometry in
            if let shownTag = controller.shownCard {
                let overlayOrigin = geometry.frame(in: .global).origin
                HelpTagPlacement(
                    anchorFrame: shownTag.anchor.frame.offsetBy(dx: -overlayOrigin.x, dy: -overlayOrigin.y),
                    maximumWidth: HelpTagMetrics.maximumWidth
                ) {
                    HelpTagBubble(text: shownTag.anchor.text)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
