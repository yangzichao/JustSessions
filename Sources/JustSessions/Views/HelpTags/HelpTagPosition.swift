import CoreGraphics

enum HelpTagPosition {
    static func origin(
        ofTagSized tagSize: CGSize, for anchorFrame: CGRect, in areaSize: CGSize, gap: CGFloat, margin: CGFloat
    ) -> CGPoint {
        let centeredLeadingEdge = anchorFrame.midX - tagSize.width / 2
        let leadingEdge = max(min(centeredLeadingEdge, areaSize.width - margin - tagSize.width), margin)
        let topBelowAnchor = anchorFrame.maxY + gap
        let topAboveAnchor = anchorFrame.minY - gap - tagSize.height
        let fitsBelow = topBelowAnchor + tagSize.height <= areaSize.height - margin
        let fitsAbove = topAboveAnchor >= margin
        return CGPoint(x: leadingEdge, y: fitsBelow || !fitsAbove ? topBelowAnchor : topAboveAnchor)
    }
}
