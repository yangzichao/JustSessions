import CoreGraphics

struct FilesPanelSizeRange {
    let minimum: CGFloat
    let maximum: CGFloat

    init(minimum: CGFloat, preferredMaximum: CGFloat, available: CGFloat) {
        self.minimum = minimum
        maximum = max(minimum, min(preferredMaximum, available))
    }

    func size(for proposedSize: CGFloat) -> CGFloat {
        min(max(proposedSize.rounded(), minimum), maximum).rounded(.down)
    }
}
