import CoreGraphics

struct MarkdownBlockFrames: Equatable {
    private(set) var tops: [CGFloat] = []
    private(set) var heights: [CGFloat] = []
    let spacing: CGFloat

    init(heights: [CGFloat] = [], spacing: CGFloat = TranscriptMarkdownBlockMetrics.spacing) {
        self.heights = heights
        self.spacing = spacing
        tops.reserveCapacity(heights.count)
        var top: CGFloat = 0
        for height in heights {
            tops.append(top)
            top += height + spacing
        }
    }

    var count: Int { heights.count }

    var totalHeight: CGFloat {
        guard let lastTop = tops.last, let lastHeight = heights.last else { return 0 }
        return lastTop + lastHeight
    }

    func indices(from minY: CGFloat, to maxY: CGFloat) -> Range<Int> {
        let first = firstIndex { tops[$0] + heights[$0] > minY }
        let end = firstIndex { tops[$0] >= maxY }
        return first..<max(first, end)
    }

    func indexOfBlock(atY y: CGFloat) -> Int? {
        guard count > 0 else { return nil }
        return min(firstIndex { tops[$0] + heights[$0] > y }, count - 1)
    }

    private func firstIndex(where isAtOrPast: (Int) -> Bool) -> Int {
        var low = 0
        var high = count
        while low < high {
            let middle = (low + high) / 2
            if isAtOrPast(middle) { high = middle } else { low = middle + 1 }
        }
        return low
    }
}
