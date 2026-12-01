import CoreGraphics
import Observation
import SwiftUI

@MainActor
@Observable
final class FilesPanelTabDrag {
    struct Dragged: Equatable {
        let item: FilesPanelTabItem
        let title: Text
        let systemImage: String
    }

    struct Drop: Equatable {
        let item: FilesPanelTabItem
        let target: FilesPanelTabDropTarget
    }

    private(set) var dragged: Dragged?
    private(set) var pointer: CGPoint = .zero
    private(set) var target: FilesPanelTabDropTarget?
    @ObservationIgnored var frames = FilesPanelTabDropFrames()

    func update(_ dragged: Dragged, pointer: CGPoint, tabGroups: FilesPanelTabGroups) {
        if self.dragged != dragged { self.dragged = dragged }
        self.pointer = pointer
        let newTarget = frames.target(for: dragged.item, at: pointer, in: tabGroups.groups, canAddGroup: tabGroups.canAddGroup)
        if target != newTarget { target = newTarget }
    }

    func end() -> Drop? {
        defer {
            dragged = nil
            target = nil
        }
        guard let dragged, let target else { return nil }
        return Drop(item: dragged.item, target: target)
    }
}
