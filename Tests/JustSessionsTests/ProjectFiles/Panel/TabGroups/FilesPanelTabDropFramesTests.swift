import CoreGraphics
import Testing

@testable import JustSessions

@MainActor
struct FilesPanelTabDropFramesTests {
    private let readme = FilesPanelTabItem.file(ProjectFileReference(host: .thisMac, path: "/p/README.md", projectPath: "/p"))

    private func frames(groups: [FilesPanelTabGroup]) -> FilesPanelTabDropFrames {
        var frames = FilesPanelTabDropFrames()
        for (row, group) in groups.enumerated() {
            let top = CGFloat(row) * 300
            frames.strips[group.id] = CGRect(x: 0, y: top, width: 360, height: 32)
            frames.contents[group.id] = CGRect(x: 0, y: top + 33, width: 360, height: 267)
            for (column, item) in group.items.enumerated() {
                frames.chips[item] = CGRect(x: 8 + CGFloat(column) * 100, y: top + 4, width: 96, height: 24)
            }
        }
        return frames
    }

    @Test func overAStripTheTabGoesBetweenTheTabsEitherSideOfThePointer() {
        let group = FilesPanelTabGroup(id: 0, items: [.files, .changes, readme], selectedItem: .files)
        let frames = frames(groups: [group])

        #expect(
            frames.target(for: readme, at: CGPoint(x: 20, y: 16), in: [group], canAddGroup: true, groupsAxis: .vertical)
                == .insert(groupID: 0, indexAmongOthers: 0))
        #expect(
            frames.target(for: readme, at: CGPoint(x: 150, y: 16), in: [group], canAddGroup: true, groupsAxis: .vertical)
                == .insert(groupID: 0, indexAmongOthers: 1))
        #expect(
            frames.target(for: .files, at: CGPoint(x: 300, y: 16), in: [group], canAddGroup: true, groupsAxis: .vertical)
                == .insert(groupID: 0, indexAmongOthers: 2))
        #expect(frames.insertionMarkX(for: readme, in: group, atIndexAmongOthers: 1) == 107)
        #expect(frames.insertionMarkX(for: readme, in: group, atIndexAmongOthers: 2) == 205)
    }

    @Test func theLowerHalfOfTheOnlyGroupSplitsItWhenItHasAnotherTab() {
        let group = FilesPanelTabGroup(id: 0, items: [.files, .changes], selectedItem: .files)
        let lone = FilesPanelTabGroup(id: 0, items: [.files], selectedItem: .files)

        #expect(
            frames(groups: [group]).target(
                for: .changes, at: CGPoint(x: 180, y: 250), in: [group], canAddGroup: true, groupsAxis: .vertical)
                == .newGroup(after: 0))
        #expect(
            frames(groups: [group]).target(
                for: .changes, at: CGPoint(x: 180, y: 100), in: [group], canAddGroup: true, groupsAxis: .vertical) == nil)
        #expect(
            frames(groups: [lone]).target(for: .files, at: CGPoint(x: 180, y: 250), in: [lone], canAddGroup: true, groupsAxis: .vertical)
                == nil)
    }

    @Test func withTwoGroupsATabDropsIntoTheOtherGroupsContent() {
        let upper = FilesPanelTabGroup(id: 0, items: [.files], selectedItem: .files)
        let lower = FilesPanelTabGroup(id: 1, items: [.changes, readme], selectedItem: .changes)
        let frames = frames(groups: [upper, lower])

        #expect(
            frames.target(for: readme, at: CGPoint(x: 180, y: 150), in: [upper, lower], canAddGroup: false, groupsAxis: .vertical)
                == .intoGroup(0))
        #expect(
            frames.target(for: readme, at: CGPoint(x: 180, y: 450), in: [upper, lower], canAddGroup: false, groupsAxis: .vertical) == nil)
        #expect(
            frames.target(for: readme, at: CGPoint(x: 180, y: 700), in: [upper, lower], canAddGroup: false, groupsAxis: .vertical) == nil)
    }

    @Test func sideBySideTheRightHalfOfTheOnlyGroupSplitsIt() {
        let group = FilesPanelTabGroup(id: 0, items: [.files, .changes], selectedItem: .files)
        let frames = frames(groups: [group])

        #expect(
            frames.target(for: .changes, at: CGPoint(x: 300, y: 100), in: [group], canAddGroup: true, groupsAxis: .horizontal)
                == .newGroup(after: 0))
        #expect(frames.target(for: .changes, at: CGPoint(x: 60, y: 250), in: [group], canAddGroup: true, groupsAxis: .horizontal) == nil)
        #expect(
            FilesPanelTabDropFrames.newGroupArea(of: CGRect(x: 0, y: 33, width: 360, height: 267), along: .horizontal)
                == CGRect(x: 180, y: 33, width: 180, height: 267))
    }
}
