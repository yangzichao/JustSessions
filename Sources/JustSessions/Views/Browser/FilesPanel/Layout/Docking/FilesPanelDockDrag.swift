import CoreGraphics
import Observation
import SwiftUI

@MainActor
@Observable
final class FilesPanelDockDrag {
    private(set) var target: FilesPanelPosition?
    @ObservationIgnored var area: CGRect = .zero

    func update(pointer: CGPoint) {
        let newTarget = Self.target(for: pointer, in: area)
        if target != newTarget { target = newTarget }
    }

    func end() -> FilesPanelPosition? {
        defer { target = nil }
        return target
    }

    static func target(for pointer: CGPoint, in area: CGRect) -> FilesPanelPosition? {
        guard area.width > 0, area.height > 0, area.contains(pointer) else { return nil }
        let shareToRightEdge = (area.maxX - pointer.x) / area.width
        let shareToBottomEdge = (area.maxY - pointer.y) / area.height
        guard min(shareToRightEdge, shareToBottomEdge) < 1.0 / 3 else { return nil }
        return shareToBottomEdge < shareToRightEdge ? .bottom : .right
    }
}

extension EnvironmentValues {
    @Entry var filesPanelDockDrag: FilesPanelDockDrag? = nil
}
