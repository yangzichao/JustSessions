import SwiftUI

struct FilesPanelSplitHandle: View {
    static let grabAreaHeight: CGFloat = 8

    let treeHeight: CGFloat
    let minimumTreeHeight: CGFloat
    let maximumTreeHeight: CGFloat
    let onChange: (CGFloat) -> Void
    let onCommit: (CGFloat) -> Void

    @State private var dragStartHeight: CGFloat?

    var body: some View {
        Color.clear
            .frame(height: Self.grabAreaHeight)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .columnResizeCursor(canShrink: treeHeight > minimumTreeHeight, canGrow: treeHeight < maximumTreeHeight, betweenRows: true)
            .gesture(
                DragGesture(minimumDistance: 1, coordinateSpace: .global)
                    .onChanged { gesture in
                        let startingHeight = dragStartHeight ?? treeHeight
                        if dragStartHeight == nil { dragStartHeight = startingHeight }
                        onChange(wholePointHeightInRange(startingHeight + gesture.translation.height))
                    }
                    .onEnded { gesture in
                        onCommit(wholePointHeightInRange((dragStartHeight ?? treeHeight) + gesture.translation.height))
                        dragStartHeight = nil
                    }
            )
            .accessibilityElement()
            .accessibilityLabel("File list height")
            .accessibilityValue("\(Int(treeHeight)) points")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: onCommit(wholePointHeightInRange(treeHeight + 20))
                case .decrement: onCommit(wholePointHeightInRange(treeHeight - 20))
                @unknown default: break
                }
            }
    }

    private func wholePointHeightInRange(_ proposedHeight: CGFloat) -> CGFloat {
        min(max(proposedHeight.rounded(), minimumTreeHeight), maximumTreeHeight)
    }
}
