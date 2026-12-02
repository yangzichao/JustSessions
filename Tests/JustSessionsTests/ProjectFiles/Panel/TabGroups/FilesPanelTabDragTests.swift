import CoreGraphics
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct FilesPanelTabDragTests {
    private let readme = ProjectFileReference(host: .thisMac, path: "/p/README.md", projectPath: "/p")
    private let notes = ProjectFileReference(host: .thisMac, path: "/p/notes.md", projectPath: "/p")

    private func makeModel() -> ProjectFilesPanelModel {
        ProjectFilesPanelModel(
            browser: ProjectFileBrowser(folderWatching: .off), makePreview: { ProjectFilePreviewModel(folderWatching: .off) })
    }

    private func dragged(_ item: FilesPanelTabItem) -> FilesPanelTabDrag.Dragged {
        FilesPanelTabDrag.Dragged(item: item, title: Text(verbatim: "tab"), systemImage: "doc")
    }

    private func layOut(_ groups: [FilesPanelTabGroup], in drag: FilesPanelTabDrag) {
        for (row, group) in groups.enumerated() {
            let top = CGFloat(row) * 300
            drag.frames.strips[group.id] = CGRect(x: 0, y: top, width: 360, height: 32)
            drag.frames.contents[group.id] = CGRect(x: 0, y: top + 33, width: 360, height: 267)
            for (column, item) in group.items.enumerated() {
                drag.frames.chips[item] = CGRect(x: 8 + CGFloat(column) * 100, y: top + 4, width: 96, height: 24)
            }
        }
    }

    private func drag(
        _ item: FilesPanelTabItem, through points: [CGPoint], in model: ProjectFilesPanelModel, using drag: FilesPanelTabDrag
    ) {
        for point in points {
            drag.update(dragged(item), pointer: point, tabGroups: model.tabGroups, groupsAxis: .vertical)
        }
        drag.end()?.perform(on: model)
    }

    @Test func aTabLetGoOnTheLowerHalfMovesIntoANewGroupBelow() {
        let model = makeModel()
        model.openFile(readme, keepsOpen: true)
        let drag = FilesPanelTabDrag()
        layOut(model.tabGroups.groups, in: drag)

        drag.update(dragged(.file(readme)), pointer: CGPoint(x: 180, y: 100), tabGroups: model.tabGroups, groupsAxis: .vertical)
        #expect(drag.target == nil)
        drag.update(dragged(.file(readme)), pointer: CGPoint(x: 180, y: 250), tabGroups: model.tabGroups, groupsAxis: .vertical)
        #expect(drag.target == .newGroup(after: model.tabGroups.groups[0].id))
        drag.end()?.perform(on: model)

        #expect(model.tabGroups.groups.map(\.items) == [[.files, .changes], [.file(readme)]])
        #expect(drag.dragged == nil && drag.target == nil)
    }

    @Test func aTabLetGoBetweenTwoTabsLandsThere() {
        let model = makeModel()
        model.openFile(readme, keepsOpen: true)
        let drag = FilesPanelTabDrag()
        layOut(model.tabGroups.groups, in: drag)

        self.drag(.file(readme), through: [CGPoint(x: 240, y: 16), CGPoint(x: 100, y: 16)], in: model, using: drag)

        #expect(model.tabGroups.groups.map(\.items) == [[.files, .file(readme), .changes]])
    }

    @Test func aTabLetGoOnTheOtherGroupMovesToItsEnd() {
        let model = makeModel()
        model.openFile(readme, keepsOpen: true)
        model.openFile(notes, keepsOpen: true)
        model.moveTabToNewGroup(.file(notes))
        let drag = FilesPanelTabDrag()
        layOut(model.tabGroups.groups, in: drag)

        self.drag(.changes, through: [CGPoint(x: 180, y: 450)], in: model, using: drag)

        #expect(model.tabGroups.groups.map(\.items) == [[.files, .file(readme)], [.file(notes), .changes]])
    }

    @Test func aTabLetGoOutsideEveryTargetStaysWhereItWas() {
        let model = makeModel()
        model.openFile(readme, keepsOpen: true)
        let drag = FilesPanelTabDrag()
        layOut(model.tabGroups.groups, in: drag)

        self.drag(.file(readme), through: [CGPoint(x: 180, y: 250), CGPoint(x: 500, y: 250)], in: model, using: drag)

        #expect(model.tabGroups.groups.map(\.items) == [[.files, .changes, .file(readme)]])
        #expect(drag.dragged == nil)
    }
}
