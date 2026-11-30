import SwiftUI

/// Lays segments side by side, each as wide as its label plus an equal share of the width left over. Its ideal width
/// is the labels' together, so a `ViewThatFits` around it switches every segment's label at once, when they no
/// longer fit side by side.
struct SegmentsSharingSpareWidthLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let idealSizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let idealWidth = idealSizes.map(\.width).reduce(0, +) + totalSpacing(between: subviews.count)
        return CGSize(width: proposal.width ?? idealWidth, height: idealSizes.map(\.height).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let idealWidths = subviews.map { $0.sizeThatFits(.unspecified).width }
        let labelsWidth = idealWidths.reduce(0, +)
        let availableWidth = bounds.width - totalSpacing(between: subviews.count)
        let spareShare = (availableWidth - labelsWidth) / CGFloat(subviews.count)
        var x = bounds.minX
        for (subview, idealWidth) in zip(subviews, idealWidths) {
            let width = labelsWidth > availableWidth ? availableWidth * idealWidth / labelsWidth : idealWidth + spareShare
            subview.place(
                at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(width: width, height: bounds.height))
            x += width + spacing
        }
    }

    private func totalSpacing(between count: Int) -> CGFloat {
        spacing * CGFloat(max(count - 1, 0))
    }
}
