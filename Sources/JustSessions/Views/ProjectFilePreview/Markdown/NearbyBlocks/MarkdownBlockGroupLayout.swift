import SwiftUI

struct MarkdownBlockGroupLayout: Layout {
    let blockIndices: Range<Int>
    let nearbyBlocks: MarkdownNearbyBlocks

    static var layoutProperties: LayoutProperties {
        var properties = LayoutProperties()
        properties.stackOrientation = .vertical
        return properties
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let heights = sizes.map(\.height)
        MainActor.assumeIsolated { nearbyBlocks.blocksWereMeasured(blockIndices, heights: heights) }
        return CGSize(width: sizes.map(\.width).max() ?? 0, height: MarkdownBlockFrames(heights: heights).totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let frames = MarkdownBlockFrames(heights: subviews.map { $0.sizeThatFits(.unspecified).height })
        for (top, subview) in zip(frames.tops, subviews) {
            subview.place(at: CGPoint(x: bounds.minX, y: bounds.minY + top), anchor: .topLeading, proposal: .unspecified)
        }
        MainActor.assumeIsolated { nearbyBlocks.blocksWerePlaced() }
    }
}
