import SwiftUI

struct MarkdownBlockGroupsLayout: Layout {
    let columnWidth: CGFloat
    let nearbyBlocks: MarkdownNearbyBlocks

    static var layoutProperties: LayoutProperties {
        var properties = LayoutProperties()
        properties.stackOrientation = .vertical
        return properties
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: columnWidth, height: frames(of: subviews).totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (top, subview) in zip(frames(of: subviews).tops, subviews) {
            subview.place(at: CGPoint(x: bounds.minX, y: bounds.minY + top), anchor: .topLeading, proposal: .unspecified)
        }
        MainActor.assumeIsolated { nearbyBlocks.blocksWerePlaced() }
    }

    private func frames(of subviews: Subviews) -> MarkdownBlockFrames {
        MarkdownBlockFrames(heights: subviews.map { $0.sizeThatFits(.unspecified).height })
    }
}
