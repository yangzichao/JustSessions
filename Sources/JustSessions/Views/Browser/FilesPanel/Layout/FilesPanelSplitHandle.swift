import SwiftUI

struct FilesPanelSplitHandle: View {
    static let grabAreaHeight: CGFloat = 8

    let topHeight: CGFloat
    let minimumTopHeight: CGFloat
    let maximumTopHeight: CGFloat
    let accessibilityLabel: LocalizedStringKey
    let onChange: (CGFloat) -> Void
    let onCommit: (CGFloat) -> Void

    @State private var dragStartHeight: CGFloat?

    var body: some View {
        Color.clear
            .frame(height: Self.grabAreaHeight)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .columnResizeCursor(canShrink: topHeight > minimumTopHeight, canGrow: topHeight < maximumTopHeight, betweenRows: true)
            .gesture(
                DragGesture(minimumDistance: 1, coordinateSpace: .global)
                    .onChanged { gesture in
                        let startingHeight = dragStartHeight ?? topHeight
                        if dragStartHeight == nil { dragStartHeight = startingHeight }
                        onChange(wholePointHeightInRange(startingHeight + gesture.translation.height))
                    }
                    .onEnded { gesture in
                        onCommit(wholePointHeightInRange((dragStartHeight ?? topHeight) + gesture.translation.height))
                        dragStartHeight = nil
                    }
            )
            .accessibilityElement()
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue("\(Int(topHeight)) points")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: onCommit(wholePointHeightInRange(topHeight + 20))
                case .decrement: onCommit(wholePointHeightInRange(topHeight - 20))
                @unknown default: break
                }
            }
    }

    private func wholePointHeightInRange(_ proposedHeight: CGFloat) -> CGFloat {
        min(max(proposedHeight.rounded(), minimumTopHeight), maximumTopHeight)
    }
}
