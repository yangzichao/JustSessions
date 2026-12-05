import SwiftUI

struct HelpTagPlacement: Layout {
    let anchorFrame: CGRect
    let maximumWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let tag = subviews.first else { return }
        let widthInsideMargins = max(bounds.width - 2 * HelpTagMetrics.windowMargin, 0)
        let tagSize = tag.sizeThatFits(ProposedViewSize(width: min(maximumWidth, widthInsideMargins), height: nil))
        let origin = HelpTagPosition.origin(
            ofTagSized: tagSize, for: anchorFrame, in: bounds.size,
            gap: HelpTagMetrics.gapFromAnchor, margin: HelpTagMetrics.windowMargin
        )
        tag.place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: ProposedViewSize(tagSize))
    }
}
