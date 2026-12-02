import SwiftUI

extension View {
    func filesPanelDocking() -> some View {
        modifier(FilesPanelDocking())
    }
}

private struct FilesPanelDocking: ViewModifier {
    @Environment(\.filesPanelDockDrag) private var dockDrag
    @AppStorage(FilesPanelPosition.userDefaultsKey) private var position = FilesPanelPosition.right

    /// SwiftUI resets it as the drag ends, whether let go or cancelled; a gesture's own `onEnded` misses a cancel.
    @GestureState private var isDragging = false

    func body(content: Content) -> some View {
        content
            .highPriorityGesture(
                DragGesture(minimumDistance: TabBarDragMetrics.minimumDistance, coordinateSpace: .global)
                    .updating($isDragging) { _, isDragging, _ in isDragging = true }
                    .onChanged { dockDrag?.update(pointer: $0.location) },
                including: dockDrag == nil ? .subviews : .all
            )
            .onChange(of: isDragging) { _, isDragging in
                guard !isDragging, let target = dockDrag?.end(), target != position else { return }
                position = target
            }
    }
}
