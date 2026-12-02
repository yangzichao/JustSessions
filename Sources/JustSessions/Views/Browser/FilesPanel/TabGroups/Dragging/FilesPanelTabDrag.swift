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

        @MainActor func perform(on model: ProjectFilesPanelModel) {
            switch target {
            case .insert(let groupID, let index):
                model.moveTab(item, toGroup: groupID, atIndexAmongOthers: index)
            case .intoGroup(let groupID):
                model.moveTab(item, toGroup: groupID, atIndexAmongOthers: .max)
            case .newGroup:
                model.moveTabToNewGroup(item)
            }
        }
    }

    private(set) var dragged: Dragged?
    private(set) var pointer: CGPoint = .zero
    private(set) var target: FilesPanelTabDropTarget?
    private(set) var groupsAxis = Axis.vertical
    @ObservationIgnored var frames = FilesPanelTabDropFrames()

    func update(_ dragged: Dragged, pointer: CGPoint, tabGroups: FilesPanelTabGroups, groupsAxis: Axis) {
        if self.dragged != dragged { self.dragged = dragged }
        self.pointer = pointer
        if self.groupsAxis != groupsAxis { self.groupsAxis = groupsAxis }
        let newTarget = frames.target(
            for: dragged.item, at: pointer, in: tabGroups.groups, canAddGroup: tabGroups.canAddGroup, groupsAxis: groupsAxis)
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
