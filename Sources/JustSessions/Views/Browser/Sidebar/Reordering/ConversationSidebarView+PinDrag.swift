import SwiftUI

extension ConversationSidebarView {
    var pinDragging: SidebarPinDragging {
        SidebarPinDragging(
            drag: pinDrag,
            rowFrames: sidebarRowFrames,
            onDrag: followPinDrag,
            onDrop: dropPinDrag,
            onCancel: { pinDrag = nil }
        )
    }

    private func followPinDrag(
        of rowID: SidebarRowID,
        in scope: SidebarPinDrag.Scope,
        scopeRows: () -> [SidebarPinDrag.Row],
        pointer: CGPoint
    ) {
        if pinDrag?.draggedRowID != rowID {
            pinDrag = SidebarPinDrag(
                scope: scope,
                dragging: rowID,
                rows: scopeRows(),
                rowFrames: sidebarRowFrames.framesByRowID,
                scopeBottom: scopeBottom(of: scope),
                otherProjectsDropArea: otherProjectsDropArea(in: scope, dragging: rowID),
                pointerY: pointer.y
            )
        }
        pinDrag?.movePointer(to: pointer)
    }

    private func scopeBottom(of scope: SidebarPinDrag.Scope) -> CGFloat? {
        switch scope {
        case .projects(let host):
            hostSections.first { $0.host == host }.flatMap { visibleProjects(in: $0).last }
                .flatMap { sidebarRowFrames.bottom(ofProject: $0.id) }
        case .sessions(let projectPath):
            sidebarRowFrames.bottom(ofProject: projectPath)
        }
    }

    private func otherProjectsDropArea(
        in scope: SidebarPinDrag.Scope,
        dragging rowID: SidebarRowID
    ) -> SidebarPinDrag.OtherProjectsDropArea? {
        guard case .projects(let host) = scope, case .project(let projectPath) = rowID,
            let move = hostSections.first(where: { $0.host == host })?.otherProjectsMove(forProject: projectPath),
            let rowFrame = sidebarRowFrames.frame(ofRow: .otherProjects(host: host))
        else { return nil }
        return SidebarPinDrag.OtherProjectsDropArea(
            rowFrame: rowFrame,
            bottom: max(rowFrame.maxY, scopeBottom(of: scope) ?? rowFrame.maxY),
            draggedProjectMove: move
        )
    }

    private func dropPinDrag() {
        guard let pinDrag else { return }
        withAnimation(SidebarPinDragMetrics.dropAnimation) {
            if let projectID = pinDrag.draggedPinID, let move = pinDrag.otherProjectsLanding {
                moveProjects([projectID], move)
            } else if let pinID = pinDrag.draggedPinID, let placement = pinDrag.placement {
                switch pinDrag.scope {
                case .projects:
                    if projects.contains(where: { $0.id == pinID }) { store.movePinnedProject(pinID, to: placement) }
                case .sessions:
                    if store.conversation(withID: pinID) != nil { store.movePinnedConversation(pinID, to: placement) }
                }
            }
            self.pinDrag = nil
        }
    }
}
