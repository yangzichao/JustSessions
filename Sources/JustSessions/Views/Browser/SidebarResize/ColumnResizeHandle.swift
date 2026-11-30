import AppKit
import SwiftUI

struct ColumnResizeHandle: View {
    enum ResizedColumn {
        case leading
        case trailing

        func widthChange(forDragBy horizontalTranslation: CGFloat) -> CGFloat {
            self == .leading ? horizontalTranslation : -horizontalTranslation
        }
    }

    static let grabAreaWidth: CGFloat = 8
    private static var coordinateSpaceThatDoesNotMoveWithTheHandle: some CoordinateSpaceProtocol { .global }

    let resizedColumn: ResizedColumn
    let accessibilityLabel: LocalizedStringKey
    let width: CGFloat
    let minimumWidth: CGFloat
    let maximumWidth: CGFloat
    let onChange: (CGFloat) -> Void
    let onCommit: (CGFloat) -> Void

    @State private var dragStartWidth: CGFloat?
    @State private var isHovering = false

    var body: some View {
        Color.clear
            .overlay {
                if isHovering { Rectangle().fill(ThemePalette.hoverFill) }
            }
            .frame(width: Self.grabAreaWidth)
            .ignoresSafeArea(edges: .top)
            .contentShape(Rectangle())
            .columnResizeCursor(canShrink: canMoveLeft, canGrow: canMoveRight)
            .onHover { isHovering = $0 }
            .gesture(
                DragGesture(minimumDistance: 1, coordinateSpace: Self.coordinateSpaceThatDoesNotMoveWithTheHandle)
                    .onChanged { gesture in
                        let startingWidth = dragStartWidth ?? width
                        if dragStartWidth == nil { dragStartWidth = startingWidth }
                        onChange(width(draggedFrom: startingWidth, by: gesture.translation.width))
                    }
                    .onEnded { gesture in
                        onCommit(width(draggedFrom: dragStartWidth ?? width, by: gesture.translation.width))
                        dragStartWidth = nil
                    }
            )
            .accessibilityElement()
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue("\(Int(width)) points")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: onCommit(wholePointWidthInRange(width + 20))
                case .decrement: onCommit(wholePointWidthInRange(width - 20))
                @unknown default: break
                }
            }
    }

    private var canMoveLeft: Bool {
        resizedColumn == .leading ? width > minimumWidth : width < maximumWidth
    }

    private var canMoveRight: Bool {
        resizedColumn == .leading ? width < maximumWidth : width > minimumWidth
    }

    private func width(draggedFrom startingWidth: CGFloat, by horizontalTranslation: CGFloat) -> CGFloat {
        wholePointWidthInRange(startingWidth + resizedColumn.widthChange(forDragBy: horizontalTranslation))
    }

    private func wholePointWidthInRange(_ proposedWidth: CGFloat) -> CGFloat {
        min(max(proposedWidth.rounded(), minimumWidth), maximumWidth)
    }
}
