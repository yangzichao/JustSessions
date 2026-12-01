import SwiftUI

extension View {
    func filesPanelTabDragging(_ dragged: FilesPanelTabDrag.Dragged, drag: FilesPanelTabDrag, model: ProjectFilesPanelModel)
        -> some View
    {
        modifier(FilesPanelTabDragging(dragged: dragged, drag: drag, model: model))
    }
}

private struct FilesPanelTabDragging: ViewModifier {
    let dragged: FilesPanelTabDrag.Dragged
    let drag: FilesPanelTabDrag
    let model: ProjectFilesPanelModel

    @Environment(\.filesPanelPosition) private var panelPosition

    /// SwiftUI resets it as the drag ends, whether let go or cancelled; a gesture's own `onEnded` misses a cancel.
    @GestureState private var isDragging = false

    func body(content: Content) -> some View {
        content
            .opacity(drag.dragged?.item == dragged.item ? 0.4 : 1)
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .global)
            } action: { frame in
                drag.frames.chips[dragged.item] = frame
            }
            .highPriorityGesture(
                DragGesture(minimumDistance: TabBarDragMetrics.minimumDistance, coordinateSpace: .global)
                    .updating($isDragging) { _, isDragging, _ in isDragging = true }
                    .onChanged {
                        drag.update(dragged, pointer: $0.location, tabGroups: model.tabGroups, groupsAxis: panelPosition.splitAxis)
                    }
            )
            .onChange(of: isDragging) { _, isDragging in
                guard !isDragging, let drop = drag.end() else { return }
                withAnimation(ThemeMotion.disclosure) { drop.perform(on: model) }
            }
    }
}
