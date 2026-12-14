import SwiftUI

struct MarkdownNearbyBlocksColumn: View {
    let markdown: PreparedTranscriptMarkdown
    let columnWidth: CGFloat
    @State private var nearbyBlocks: MarkdownNearbyBlocks

    init(
        markdown: PreparedTranscriptMarkdown, columnWidth: CGFloat, viewportHeight: CGFloat, fontSize: CGFloat,
        place: FilesPanelScrollPlace?, recordPlace: @escaping (FilesPanelScrollPlace) -> Void
    ) {
        self.markdown = markdown
        self.columnWidth = columnWidth
        _nearbyBlocks = State(
            initialValue: MarkdownNearbyBlocks(
                blocks: markdown.blocks, columnWidth: columnWidth, viewportHeight: viewportHeight, fontSize: fontSize, place: place,
                recordPlace: recordPlace))
    }

    var body: some View {
        MarkdownBlockGroupsLayout(columnWidth: columnWidth, nearbyBlocks: nearbyBlocks) {
            MarkdownBlockGroups(markdown: markdown, nearbyBlocks: nearbyBlocks)
        }
        .background { EnclosingScrollViewProbe(follower: nearbyBlocks) }
        .onChange(of: columnWidth) { _, newWidth in nearbyBlocks.columnWidthChanged(to: newWidth) }
    }
}

private struct MarkdownBlockGroups: View {
    let markdown: PreparedTranscriptMarkdown
    let nearbyBlocks: MarkdownNearbyBlocks

    var body: some View {
        ForEach(Array(nearbyBlocks.groups(of: markdown.blocks).enumerated()), id: \.offset) { groupIndex, group in
            MarkdownBlockGroupView(markdown: markdown, groupIndex: groupIndex, group: group, nearbyBlocks: nearbyBlocks)
        }
    }
}

private struct MarkdownBlockGroupView: View {
    let markdown: PreparedTranscriptMarkdown
    let groupIndex: Int
    let group: MarkdownBlockGroup
    let nearbyBlocks: MarkdownNearbyBlocks

    var body: some View {
        let blockIndices = MarkdownBlockGroup.blockIndices(inGroup: groupIndex, ofBlocks: markdown.blocks.count)
        if group.isBuilt {
            MarkdownBlockGroupLayout(blockIndices: blockIndices, nearbyBlocks: nearbyBlocks) {
                ForEach(blockIndices, id: \.self) { index in
                    let block = markdown.blocks[index]
                    MarkdownNearbyBlockRow(
                        block: block, segmentIndex: markdown.segmentStarts[block.id] ?? 0, slot: nearbyBlocks.slot(at: index))
                }
            }
        } else {
            Color.clear.frame(width: 0, height: nearbyBlocks.estimatedHeight(ofBlocks: blockIndices))
        }
    }
}

private struct MarkdownNearbyBlockRow: View {
    let block: TranscriptMarkdownBlock
    let segmentIndex: Int
    let slot: MarkdownBlockSlot

    var body: some View {
        if let width = slot.laidOutWidth {
            TranscriptMarkdownBlockRow(block: block, segmentIndex: segmentIndex)
                .environment(\.transcriptColumnWidth, width)
                .frame(width: width, alignment: .leading)
        } else {
            Color.clear.frame(width: 0, height: slot.estimatedHeight)
        }
    }
}
