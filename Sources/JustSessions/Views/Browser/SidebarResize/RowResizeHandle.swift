import SwiftUI

struct RowResizeHandle: View {
    enum ResizedRow {
        case above
        case below

        func heightChange(forDragBy verticalTranslation: CGFloat) -> CGFloat {
            self == .above ? verticalTranslation : -verticalTranslation
        }
    }

    static let grabAreaHeight: CGFloat = 8

    let resizedRow: ResizedRow
    let accessibilityLabel: LocalizedStringKey
    let height: CGFloat
    let minimumHeight: CGFloat
    let maximumHeight: CGFloat
    let onChange: (CGFloat) -> Void
    let onCommit: (CGFloat) -> Void

    @State private var dragStartHeight: CGFloat?

    var body: some View {
        Color.clear
            .frame(height: Self.grabAreaHeight)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .columnResizeCursor(canShrink: canMoveUp, canGrow: canMoveDown, betweenRows: true)
            .gesture(
                DragGesture(minimumDistance: 1, coordinateSpace: .global)
                    .onChanged { gesture in
                        let startingHeight = dragStartHeight ?? height
                        if dragStartHeight == nil { dragStartHeight = startingHeight }
                        onChange(height(draggedFrom: startingHeight, by: gesture.translation.height))
                    }
                    .onEnded { gesture in
                        onCommit(height(draggedFrom: dragStartHeight ?? height, by: gesture.translation.height))
                        dragStartHeight = nil
                    }
            )
            .accessibilityElement()
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue("\(Int(height)) points")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: onCommit(wholePointHeightInRange(height + 20))
                case .decrement: onCommit(wholePointHeightInRange(height - 20))
                @unknown default: break
                }
            }
    }

    private var canMoveUp: Bool {
        resizedRow == .above ? height > minimumHeight : height < maximumHeight
    }

    private var canMoveDown: Bool {
        resizedRow == .above ? height < maximumHeight : height > minimumHeight
    }

    private func height(draggedFrom startingHeight: CGFloat, by verticalTranslation: CGFloat) -> CGFloat {
        wholePointHeightInRange(startingHeight + resizedRow.heightChange(forDragBy: verticalTranslation))
    }

    private func wholePointHeightInRange(_ proposedHeight: CGFloat) -> CGFloat {
        min(max(proposedHeight.rounded(), minimumHeight), maximumHeight)
    }
}
