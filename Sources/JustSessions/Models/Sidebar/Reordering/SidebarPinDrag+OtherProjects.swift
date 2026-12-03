import CoreGraphics

extension SidebarPinDrag {
    struct OtherProjectsDropArea: Equatable {
        let rowFrame: CGRect
        let bottom: CGFloat
        let draggedProjectMove: OtherProjectsMove
    }

    var otherProjectsLanding: OtherProjectsMove? {
        guard !isPointerBesideList, landingGap == nil, let area = otherProjectsDropArea else { return nil }
        switch area.draggedProjectMove {
        case .outOfOtherProjects:
            return pointerY < area.rowFrame.minY ? .outOfOtherProjects : nil
        case .intoOtherProjects:
            return area.rowFrame.minY <= pointerY && pointerY < area.bottom ? .intoOtherProjects : nil
        }
    }
}
