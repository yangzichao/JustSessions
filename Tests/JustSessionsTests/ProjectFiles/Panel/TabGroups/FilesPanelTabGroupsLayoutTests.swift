import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct FilesPanelTabGroupsLayoutTests {
    private let panelSize = CGSize(width: 360, height: 600)
    private let project = ProjectLocation(host: .thisMac, path: "/p")
    private let readme = ProjectFileReference(host: .thisMac, path: "/p/README.md", projectPath: "/p")
    private let notes = ProjectFileReference(host: .thisMac, path: "/p/notes.md", projectPath: "/p")

    @MainActor
    private final class Panel {
        let settings: IsolatedUserDefaults
        let store: ConversationStore
        let model: ProjectFilesPanelModel
        let drag = FilesPanelTabDrag()

        init(project: ProjectLocation) throws {
            settings = try IsolatedUserDefaults()
            store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
            model = ProjectFilesPanelModel(
                browser: ProjectFileBrowser(lister: FakeProjectFolders([project.path: []]).lister, folderWatching: .off),
                makePreview: { ProjectFilePreviewModel(folderWatching: .off) }, changes: ProjectChangesModel(folderWatching: .off))
            model.follow(project, hostIsDisconnected: false)
        }

        var view: some View {
            FilesPanel(
                store: store, model: model, tabArrangement: .constant(.standard), searchText: .constant(""),
                isExpanded: .constant(false), drag: drag)
        }

        func dragged(_ item: FilesPanelTabItem) -> FilesPanelTabDrag.Dragged {
            FilesPanelTabDrag.Dragged(item: item, title: Text(verbatim: "tab"), systemImage: "doc")
        }

        func close() { settings.removeSuite() }
    }

    @Test func twoGroupsStackOneAboveTheOtherAtTheSavedHeight() async throws {
        let panel = try Panel(project: project)
        defer { panel.close() }
        panel.model.openFile(readme, keepsOpen: true)
        panel.model.moveTabToNewGroup(.file(readme))
        let fixture = try PanelLayoutRenderingFixture(
            size: panelSize, savedSettings: ["filesPanelTabGroupFraction": 0.4], content: panel.view)
        defer { fixture.close() }
        try await fixture.settle()

        let groups = panel.model.tabGroups.groups
        let upperStrip = try #require(panel.drag.frames.strips[groups[0].id])
        let upperContent = try #require(panel.drag.frames.contents[groups[0].id])
        let lowerStrip = try #require(panel.drag.frames.strips[groups[1].id])
        let lowerContent = try #require(panel.drag.frames.contents[groups[1].id])
        let splitLine = upperStrip.maxY + 0.4 * (panelSize.height - upperStrip.maxY)
        #expect(upperStrip.minY == 0)
        #expect(abs(upperContent.minY - upperStrip.maxY) <= 1)
        #expect(abs(upperContent.maxY - splitLine) <= 1)
        #expect(abs(lowerStrip.minY - splitLine) <= 1)
        #expect(abs(lowerContent.maxY - panelSize.height) <= 1)
        #expect(lowerStrip.width == panelSize.width)
    }

    @Test func eachGroupKeepsAtLeast120Points() async throws {
        let panel = try Panel(project: project)
        defer { panel.close() }
        panel.model.moveTabToNewGroup(.changes)
        let fixture = try PanelLayoutRenderingFixture(
            size: panelSize, savedSettings: ["filesPanelTabGroupFraction": 0.95], content: panel.view)
        defer { fixture.close() }
        try await fixture.settle()

        let lowerStrip = try #require(panel.drag.frames.strips[panel.model.tabGroups.groups[1].id])
        #expect(abs(lowerStrip.minY - (panelSize.height - 120)) <= 1)
    }

    @Test func aTabDraggedOverTheRenderedPanelLandsWhereThePointerIs() async throws {
        let panel = try Panel(project: project)
        defer { panel.close() }
        panel.model.openFile(readme, keepsOpen: true)
        panel.model.openFile(notes, keepsOpen: true)
        panel.model.selectTab(.files)
        let fixture = try PanelLayoutRenderingFixture(size: panelSize, content: panel.view)
        defer { fixture.close() }
        try await fixture.settle()
        let group = panel.model.tabGroups.groups[0]
        let filesChip = try #require(panel.drag.frames.chips[.files])
        let content = try #require(panel.drag.frames.contents[group.id])
        let tabGroups = panel.model.tabGroups

        panel.drag.update(
            panel.dragged(.file(notes)), pointer: CGPoint(x: filesChip.minX + 2, y: filesChip.midY), tabGroups: tabGroups,
            groupsAxis: .vertical)
        #expect(panel.drag.target == .insert(groupID: group.id, indexAmongOthers: 0))
        panel.drag.update(
            panel.dragged(.file(notes)), pointer: CGPoint(x: content.midX, y: content.minY + 20), tabGroups: tabGroups,
            groupsAxis: .vertical)
        #expect(panel.drag.target == nil)
        panel.drag.update(
            panel.dragged(.file(notes)), pointer: CGPoint(x: content.midX, y: content.maxY - 20), tabGroups: tabGroups,
            groupsAxis: .vertical)
        #expect(panel.drag.target == .newGroup(after: group.id))
        panel.drag.end()?.perform(on: panel.model)
        try await fixture.settle()

        let groups = panel.model.tabGroups.groups
        #expect(groups.map(\.items) == [[.files, .changes, .file(readme)], [.file(notes)]])
        let lowerStrip = try #require(panel.drag.frames.strips[groups[1].id])
        let upperChangesChip = try #require(panel.drag.frames.chips[.changes])
        panel.drag.update(
            panel.dragged(.changes), pointer: CGPoint(x: lowerStrip.maxX - 10, y: lowerStrip.midY), tabGroups: panel.model.tabGroups,
            groupsAxis: .vertical)
        #expect(panel.drag.target == .insert(groupID: groups[1].id, indexAmongOthers: 1))
        panel.drag.end()?.perform(on: panel.model)
        #expect(panel.model.tabGroups.groups.map(\.items) == [[.files, .file(readme)], [.file(notes), .changes]])
        #expect(upperChangesChip.maxY < lowerStrip.minY)
    }

    @Test func aNewStripScrollsItsSelectedTabIntoSight() async throws {
        let panel = try Panel(project: project)
        defer { panel.close() }
        let names = ["README.md", "notes.md", "Package.swift", "Sources.swift", "data.csv"]
        for name in names {
            panel.model.openFile(ProjectFileReference(host: .thisMac, path: "/p/" + name, projectPath: "/p"), keepsOpen: true)
        }
        let narrowPanel = CGSize(width: 240, height: 500)
        let fixture = try PanelLayoutRenderingFixture(size: narrowPanel, content: panel.view)
        defer { fixture.close() }
        try await fixture.settle()

        let selectedChip = try #require(panel.drag.frames.chips[panel.model.tabGroups.groups[0].selectedItem])
        #expect(selectedChip.minX >= 0)
        #expect(selectedChip.maxX <= narrowPanel.width)
    }

    @Test func theInsertionMarkShowsAboveTheHeldTab() async throws {
        let panel = try Panel(project: project)
        defer { panel.close() }
        panel.model.openFile(readme, keepsOpen: true)
        panel.model.openFile(notes, keepsOpen: true)
        panel.model.selectTab(.files)
        let fixture = try PanelLayoutRenderingFixture(size: panelSize, content: panel.view)
        defer { fixture.close() }
        try await fixture.settle()
        let changesChip = try #require(panel.drag.frames.chips[.changes])
        let pointer = CGPoint(x: changesChip.minX + 10, y: changesChip.midY)
        let mark = CGPoint(x: changesChip.minX - 1, y: changesChip.midY)

        panel.drag.update(panel.dragged(.file(notes)), pointer: pointer, tabGroups: panel.model.tabGroups, groupsAxis: .vertical)
        #expect(panel.drag.target == .insert(groupID: panel.model.tabGroups.groups[0].id, indexAmongOthers: 1))
        let withMark = try await capturedAfterAnimations(fixture)
        panel.drag.frames = FilesPanelTabDropFrames()
        panel.drag.update(panel.dragged(.file(notes)), pointer: pointer, tabGroups: panel.model.tabGroups, groupsAxis: .vertical)
        #expect(panel.drag.target == nil)
        let withoutMark = try await capturedAfterAnimations(fixture)

        #expect(try withMark.colorValue(atX: mark.x, y: mark.y) != withoutMark.colorValue(atX: mark.x, y: mark.y))
    }

    @Test func theHeldTabIsAsWideAsItsTitle() async throws {
        let panel = try Panel(project: project)
        defer { panel.close() }
        panel.model.openFile(readme, keepsOpen: true)
        let fixture = try PanelLayoutRenderingFixture(size: panelSize, content: panel.view)
        defer { fixture.close() }
        let before = try await fixture.capture()
        let content = try #require(panel.drag.frames.contents[panel.model.tabGroups.groups[0].id])
        let pointer = CGPoint(x: content.midX, y: content.minY + 60)

        panel.drag.update(panel.dragged(.file(readme)), pointer: pointer, tabGroups: panel.model.tabGroups, groupsAxis: .vertical)
        #expect(panel.drag.target == nil)
        let during = try await capturedAfterAnimations(fixture)

        #expect(try during.colorValue(atX: pointer.x, y: pointer.y) != before.colorValue(atX: pointer.x, y: pointer.y))
        for x in [pointer.x - 80, pointer.x + 80] {
            #expect(try during.colorValue(atX: x, y: pointer.y) == before.colorValue(atX: x, y: pointer.y))
        }
    }

    @Test func theDropAreaShowsOverTheLowerHalfWhileATabIsHeldThere() async throws {
        let panel = try Panel(project: project)
        defer { panel.close() }
        panel.model.openFile(readme, keepsOpen: true)
        let fixture = try PanelLayoutRenderingFixture(size: panelSize, content: panel.view)
        defer { fixture.close() }
        let before = try await fixture.capture()
        let content = try #require(panel.drag.frames.contents[panel.model.tabGroups.groups[0].id])
        let lowerPoint = CGPoint(x: content.minX + 40, y: content.maxY - 40)
        let upperPoint = CGPoint(x: content.minX + 40, y: content.minY + 40)

        panel.drag.update(
            panel.dragged(.file(readme)), pointer: CGPoint(x: content.maxX - 40, y: content.maxY - 40), tabGroups: panel.model.tabGroups,
            groupsAxis: .vertical)
        try await fixture.settle()
        let during = try await fixture.capture()
        _ = panel.drag.end()
        try await fixture.settle()
        let after = try await fixture.capture()

        #expect(try during.colorValue(atX: lowerPoint.x, y: lowerPoint.y) != before.colorValue(atX: lowerPoint.x, y: lowerPoint.y))
        #expect(try during.colorValue(atX: upperPoint.x, y: upperPoint.y) == before.colorValue(atX: upperPoint.x, y: upperPoint.y))
        #expect(try after.colorValue(atX: lowerPoint.x, y: lowerPoint.y) == before.colorValue(atX: lowerPoint.x, y: lowerPoint.y))
    }

    @Test func atTheBottomADropOnTheRightHalfSplitsTheGroupsSideBySide() async throws {
        let panel = try Panel(project: project)
        defer { panel.close() }
        panel.model.openFile(readme, keepsOpen: true)
        let bottomPanel = CGSize(width: 1000, height: 300)
        let fixture = try PanelLayoutRenderingFixture(
            size: bottomPanel, content: panel.view.environment(\.filesPanelPosition, .bottom))
        defer { fixture.close() }
        let before = try await capturedAfterAnimations(fixture)
        let group = panel.model.tabGroups.groups[0]
        let content = try #require(panel.drag.frames.contents[group.id])
        let rightHalf = CGPoint(x: content.maxX - 60, y: content.midY)
        let leftHalf = CGPoint(x: content.minX + 60, y: content.midY)

        panel.drag.update(
            panel.dragged(.file(readme)), pointer: CGPoint(x: content.minX + 40, y: content.maxY - 20),
            tabGroups: panel.model.tabGroups, groupsAxis: .horizontal)
        #expect(panel.drag.target == nil)
        panel.drag.update(
            panel.dragged(.file(readme)), pointer: CGPoint(x: content.maxX - 40, y: content.minY + 20),
            tabGroups: panel.model.tabGroups, groupsAxis: .horizontal)
        #expect(panel.drag.target == .newGroup(after: group.id))
        let during = try await capturedAfterAnimations(fixture)
        panel.drag.end()?.perform(on: panel.model)
        try await fixture.settle()

        let groups = panel.model.tabGroups.groups
        let headerStrip = try #require(panel.drag.frames.strips[groups[0].id])
        let leftContent = try #require(panel.drag.frames.contents[groups[0].id])
        let rightStrip = try #require(panel.drag.frames.strips[groups[1].id])
        #expect(leftContent.minX == 0)
        #expect(abs(leftContent.maxX - bottomPanel.width / 2) <= 1)
        #expect(abs(rightStrip.minX - (bottomPanel.width / 2 + 1)) <= 1)
        #expect(abs(rightStrip.maxX - bottomPanel.width) <= 1)
        #expect(headerStrip.minY == 0)
        #expect(abs(rightStrip.minY - headerStrip.maxY) <= 1)
        #expect(abs(leftContent.minY - headerStrip.maxY) <= 1)
        #expect(try during.colorValue(atX: rightHalf.x, y: rightHalf.y) != before.colorValue(atX: rightHalf.x, y: rightHalf.y))
        #expect(try during.colorValue(atX: leftHalf.x, y: leftHalf.y) == before.colorValue(atX: leftHalf.x, y: leftHalf.y))
    }

    private func capturedAfterAnimations(_ fixture: PanelLayoutRenderingFixture) async throws -> RenderedPanelLayout {
        try await Task.sleep(for: .milliseconds(300))
        return try await fixture.capture()
    }
}
