import CoreGraphics
import Observation

@MainActor
@Observable
final class MarkdownBlockSlot {
    let estimatedHeight: CGFloat
    var laidOutWidth: CGFloat?

    init(estimatedHeight: CGFloat) {
        self.estimatedHeight = estimatedHeight
    }
}
