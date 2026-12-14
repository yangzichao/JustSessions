import CoreGraphics
import Foundation

@MainActor
final class MarkdownNearbyBlocks: EnclosingScrollViewFollower {
    private struct ReadingPlace {
        let blockIndex: Int
        let offset: CGFloat
    }

    private static let extraViewportsAround: CGFloat = 1
    private static let extraViewportsBelowWhileResizing: CGFloat = 0.25
    private static let maximumPassCount = 8
    private static let pauseAfterResizing: Duration = .milliseconds(120)

    weak var probe: EnclosingScrollViewProbeView?
    private(set) var frames = MarkdownBlockFrames()
    private var blocks: [TranscriptMarkdownBlock]
    private var slots: [MarkdownBlockSlot] = []
    private var groups: [MarkdownBlockGroup] = []
    private var measuredHeights: [CGFloat] = []
    private var columnWidth: CGFloat
    private let fontSize: CGFloat
    private let viewportHeight: CGFloat
    private let recordPlace: (FilesPanelScrollPlace) -> Void
    private var readingPlace: ReadingPlace?
    private var placeToRestore: ReadingPlace?
    private var viewportTopAtReadingPlace: CGFloat?
    private var isLayingOutBlocks = false
    private var hasScheduledLayout = false
    private var layoutAfterResizing: Task<Void, Never>?

    init(
        blocks: [TranscriptMarkdownBlock], columnWidth: CGFloat, viewportHeight: CGFloat, fontSize: CGFloat,
        place: FilesPanelScrollPlace?, recordPlace: @escaping (FilesPanelScrollPlace) -> Void
    ) {
        self.blocks = blocks
        self.columnWidth = columnWidth
        self.viewportHeight = viewportHeight
        self.fontSize = fontSize
        self.recordPlace = recordPlace
        if case .markdownBlock(let index, let offset) = place, blocks.indices.contains(index) {
            readingPlace = ReadingPlace(blockIndex: index, offset: offset)
            placeToRestore = readingPlace
        }
    }

    func groups(of shownBlocks: [TranscriptMarkdownBlock]) -> ArraySlice<MarkdownBlockGroup> {
        if slots.isEmpty || shownBlocks != blocks { show(shownBlocks) }
        return groups[..<MarkdownBlockGroup.count(ofBlocks: blocks.count)]
    }

    func slot(at index: Int) -> MarkdownBlockSlot { slots[index] }

    func estimatedHeight(ofBlocks indices: Range<Int>) -> CGFloat {
        MarkdownBlockFrames(heights: slots[indices].map(\.estimatedHeight)).totalHeight
    }

    func columnWidthChanged(to newWidth: CGFloat) {
        guard newWidth != columnWidth else { return }
        columnWidth = newWidth
        placeToRestore = readingPlace
        if let visible = probe?.visibleRange, hasFramesOfShownBlocks {
            let extraBelow = (visible.maxY - visible.minY) * Self.extraViewportsBelowWhileResizing
            layOut(frames.indices(from: visible.minY, to: visible.maxY + extraBelow))
        }
        layoutAfterResizing?.cancel()
        layoutAfterResizing = Task { [weak self] in
            try? await Task.sleep(for: Self.pauseAfterResizing)
            guard !Task.isCancelled, let self else { return }
            layoutAfterResizing = nil
            layOutNearbyBlocks()
        }
    }

    func blocksWereMeasured(_ indices: Range<Int>, heights: [CGFloat]) {
        guard indices.upperBound <= measuredHeights.count, measuredHeights[indices] != heights[...] else { return }
        measuredHeights.replaceSubrange(indices, with: heights)
    }

    func blocksWerePlaced() {
        guard measuredHeights != frames.heights else { return }
        frames = MarkdownBlockFrames(heights: measuredHeights)
        if !isLayingOutBlocks, placeToRestore != nil || showsAStaleBlock { scheduleLayout() }
    }

    func probeWasLaidOut() {
        guard !isLayingOutBlocks else { return }
        if let placeToRestore, hasFramesOfShownBlocks { scroll(to: placeToRestore) }
        scheduleLayout()
    }

    func viewportDidChange() {
        guard !isLayingOutBlocks else { return }
        if placeToRestore == nil, probe?.visibleRange?.minY != viewportTopAtReadingPlace { recordCurrentPlace() }
        scheduleLayout()
    }

    private func show(_ newBlocks: [TranscriptMarkdownBlock]) {
        let areFirstBlocks = slots.isEmpty
        blocks = newBlocks
        if let readingPlace, !blocks.indices.contains(readingPlace.blockIndex) { forgetPlace() }
        if slots.count < blocks.count { slots.append(contentsOf: (slots.count..<blocks.count).map(makeSlot)) }
        while groups.count < MarkdownBlockGroup.count(ofBlocks: blocks.count) { groups.append(MarkdownBlockGroup()) }
        measuredHeights = blocks.indices.map { $0 < measuredHeights.count ? measuredHeights[$0] : slots[$0].estimatedHeight }
        if areFirstBlocks { layOutFirstBlocks() } else { scheduleLayout() }
    }

    private func forgetPlace() {
        readingPlace = nil
        placeToRestore = nil
    }

    private var hasFramesOfShownBlocks: Bool { frames.count == blocks.count }

    private func layOutFirstBlocks() {
        guard columnWidth > 0 else { return }
        let first = placeToRestore?.blockIndex ?? 0
        var end = first
        var height: CGFloat = 0
        while end < blocks.count, height < viewportHeight * (1 + Self.extraViewportsBelowWhileResizing) {
            height += slots[end].estimatedHeight + TranscriptMarkdownBlockMetrics.spacing
            end += 1
        }
        layOut(first..<end)
    }

    private func layOut(_ indices: some Sequence<Int>) {
        for index in indices {
            slots[index].laidOutWidth = columnWidth
            groups[MarkdownBlockGroup.index(ofBlock: index)].build()
        }
    }

    private func makeSlot(at index: Int) -> MarkdownBlockSlot {
        MarkdownBlockSlot(
            estimatedHeight: MarkdownBlockHeightEstimate.height(of: blocks[index], columnWidth: columnWidth, fontSize: fontSize))
    }

    private var showsAStaleBlock: Bool {
        guard let visible = probe?.visibleRange, hasFramesOfShownBlocks else { return false }
        return frames.indices(from: visible.minY, to: visible.maxY).contains { slots[$0].laidOutWidth != columnWidth }
    }

    private func recordCurrentPlace() {
        guard let visible = probe?.visibleRange, hasFramesOfShownBlocks, let index = frames.indexOfBlock(atY: visible.minY)
        else { return }
        let place = ReadingPlace(blockIndex: index, offset: visible.minY - frames.tops[index])
        readingPlace = place
        viewportTopAtReadingPlace = visible.minY
        recordPlace(.markdownBlock(index: place.blockIndex, offset: place.offset))
    }

    private func scheduleLayout() {
        guard !hasScheduledLayout else { return }
        hasScheduledLayout = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            hasScheduledLayout = false
            layOutNearbyBlocks()
        }
    }

    private func layOutNearbyBlocks() {
        guard !isLayingOutBlocks, columnWidth > 0, let probe, hasFramesOfShownBlocks, frames.count > 0 else { return }
        isLayingOutBlocks = true
        defer { isLayingOutBlocks = false }
        for _ in 0..<Self.maximumPassCount {
            if let placeToRestore { scroll(to: placeToRestore) }
            guard let visible = probe.visibleRange, let topIndex = frames.indexOfBlock(atY: visible.minY) else { return }
            let extra = layoutAfterResizing == nil ? (visible.maxY - visible.minY) * Self.extraViewportsAround : 0
            let staleIndices = frames.indices(from: visible.minY - extra, to: visible.maxY + extra)
                .filter { slots[$0].laidOutWidth != columnWidth }
            guard !staleIndices.isEmpty else { break }
            let place = placeToRestore ?? ReadingPlace(blockIndex: topIndex, offset: visible.minY - frames.tops[topIndex])
            layOut(staleIndices)
            probe.layOutNow()
            guard hasFramesOfShownBlocks else { return }
            scroll(to: place)
        }
        guard layoutAfterResizing == nil else { return }
        if placeToRestore == nil { recordCurrentPlace() }
        placeToRestore = nil
        viewportTopAtReadingPlace = probe.visibleRange?.minY
    }

    private func scroll(to place: ReadingPlace) {
        guard frames.tops.indices.contains(place.blockIndex) else { return }
        probe?.scroll(toY: frames.tops[place.blockIndex] + place.offset)
    }
}
