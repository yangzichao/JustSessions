import SwiftUI

struct FilesPanelTabDropHighlight: View {
    let drag: FilesPanelTabDrag
    let groups: [FilesPanelTabGroup]

    private static let outlineWidth: CGFloat = 2
    private static let insertionMarkWidth: CGFloat = 2

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            ZStack(alignment: .topLeading) {
                if let target = drag.target {
                    areaMark(target)
                        .offset(x: -origin.x, y: -origin.y)
                }
                if let dragged = drag.dragged {
                    FilesPanelDraggedTabChip(dragged: dragged)
                        .position(x: drag.pointer.x - origin.x, y: drag.pointer.y - origin.y)
                }
                if let dragged = drag.dragged, let target = drag.target {
                    insertionMark(target, for: dragged.item)
                        .offset(x: -origin.x, y: -origin.y)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .animation(TabBarDragMetrics.slideAnimation, value: drag.target)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func insertionMark(_ target: FilesPanelTabDropTarget, for item: FilesPanelTabItem) -> some View {
        if case .insert(let groupID, let index) = target, let group = groups.first(where: { $0.id == groupID }),
            let strip = drag.frames.strips[groupID],
            let markX = drag.frames.insertionMarkX(for: item, in: group, atIndexAmongOthers: index)
        {
            Capsule()
                .fill(ThemePalette.ink)
                .frame(width: Self.insertionMarkWidth, height: FilesPanelTabStrip.chipHeight)
                .offset(x: markX - Self.insertionMarkWidth / 2, y: strip.midY - FilesPanelTabStrip.chipHeight / 2)
        }
    }

    @ViewBuilder
    private func areaMark(_ target: FilesPanelTabDropTarget) -> some View {
        switch target {
        case .insert:
            EmptyView()
        case .intoGroup(let groupID):
            if let content = drag.frames.contents[groupID] {
                area(content)
            }
        case .newGroup(let groupID):
            if let content = drag.frames.contents[groupID] {
                area(CGRect(x: content.minX, y: content.midY, width: content.width, height: content.height / 2))
            }
        }
    }

    private func area(_ frame: CGRect) -> some View {
        ZStack {
            RoundedRectangle(.card)
                .fill(ThemePalette.pressedFill)
            RoundedRectangle(.card)
                .strokeBorder(ThemePalette.ink, lineWidth: Self.outlineWidth)
        }
        .padding(4)
        .frame(width: frame.width, height: frame.height)
        .offset(x: frame.minX, y: frame.minY)
        .transition(.opacity)
    }
}
