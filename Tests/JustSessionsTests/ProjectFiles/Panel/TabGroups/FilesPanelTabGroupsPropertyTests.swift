import Testing

@testable import JustSessions

@MainActor
struct FilesPanelTabGroupsPropertyTests {
    private enum Step: CustomStringConvertible {
        case open(ProjectFileReference, keepsOpen: Bool)
        case keepOpen(ProjectFileReference)
        case select(FilesPanelTabItem)
        case close(ProjectFileReference)
        case closeOthers(ProjectFileReference)
        case closeAfter(ProjectFileReference)
        case closeGroup(ProjectFileReference)
        case move(FilesPanelTabItem, toGroupAt: Int, index: Int)
        case moveToNewGroup(FilesPanelTabItem)
        case followAnotherProject

        var description: String {
            switch self {
            case .open(let file, let keepsOpen): "open \(file.name)\(keepsOpen ? " kept" : "")"
            case .keepOpen(let file): "keep \(file.name)"
            case .select(let item): "select \(Self.name(item))"
            case .close(let file): "close \(file.name)"
            case .closeOthers(let file): "close others than \(file.name)"
            case .closeAfter(let file): "close after \(file.name)"
            case .closeGroup(let file): "close group of \(file.name)"
            case .move(let item, let group, let index): "move \(Self.name(item)) to group \(group) at \(index)"
            case .moveToNewGroup(let item): "split \(Self.name(item))"
            case .followAnotherProject: "follow another project"
            }
        }

        static func name(_ item: FilesPanelTabItem) -> String {
            switch item {
            case .files: "Files"
            case .changes: "Changes"
            case .file(let file): file.name
            }
        }
    }

    private static let files = ["a.md", "b.swift", "c.png", "d.txt", "e.md"].map {
        ProjectFileReference(host: .thisMac, path: "/p/" + $0, projectPath: "/p")
    }
    private static let projects = [ProjectLocation(host: .thisMac, path: "/p"), ProjectLocation(host: .thisMac, path: "/q")]

    @Test func everySequenceOfTabActionsKeepsTheGroupsWhole() {
        var generator = SeededRandomNumberGenerator(seed: 0x7AB5)
        var stepCount = 0
        var splitCount = 0

        for _ in 0..<300 {
            let model = ProjectFilesPanelModel(
                browser: ProjectFileBrowser(folderWatching: .off), makePreview: { ProjectFilePreviewModel(folderWatching: .off) },
                changes: ProjectChangesModel(folderWatching: .off))
            var projectIndex = 0
            var history: [Step] = []
            for _ in 0..<40 {
                let step = randomStep(in: model.tabGroups, using: &generator)
                history.append(step)
                let before = model.tabGroups.groups
                perform(step, on: model, projectIndex: &projectIndex)
                stepCount += 1
                if model.tabGroups.groups.count > before.count { splitCount += 1 }
                let failures = invariantFailures(of: model) + postconditionFailures(of: step, before: before, after: model.tabGroups)
                guard failures.isEmpty else {
                    Issue.record("\(failures.joined(separator: "; ")) after: \(history.map(\.description).joined(separator: ", "))")
                    return
                }
            }
        }

        #expect(stepCount == 12_000)
        #expect(splitCount > 300)
    }

    private func randomStep(in tabGroups: FilesPanelTabGroups, using generator: inout SeededRandomNumberGenerator) -> Step {
        let file = Self.files.randomElement(using: &generator)!
        let openFiles = tabGroups.groups.flatMap(\.files)
        let openFile = openFiles.randomElement(using: &generator) ?? file
        let items = tabGroups.groups.flatMap(\.items)
        let item = items.randomElement(using: &generator)!
        switch Int.random(in: 0..<20, using: &generator) {
        case 0..<5: return .open(file, keepsOpen: Bool.random(using: &generator))
        case 5: return .keepOpen(openFile)
        case 6, 7: return .select(item)
        case 8, 9: return .close(openFile)
        case 10: return .closeOthers(openFile)
        case 11: return .closeAfter(openFile)
        case 12: return .closeGroup(openFile)
        case 13..<16:
            return .move(
                item, toGroupAt: Int.random(in: 0..<tabGroups.groups.count, using: &generator),
                index: Int.random(in: -1...7, using: &generator))
        case 16..<19: return .moveToNewGroup(item)
        default: return .followAnotherProject
        }
    }

    private func perform(_ step: Step, on model: ProjectFilesPanelModel, projectIndex: inout Int) {
        switch step {
        case .open(let file, let keepsOpen): model.openFile(file, keepsOpen: keepsOpen)
        case .keepOpen(let file): model.tabGroups.keepOpen(file)
        case .select(let item): model.selectTab(item)
        case .close(let file): model.closeFile(file)
        case .closeOthers(let file): model.closeFiles(otherThan: file)
        case .closeAfter(let file): model.closeFiles(after: file)
        case .closeGroup(let file): model.closeFiles(inGroupOf: file)
        case .move(let item, let groupIndex, let index):
            model.moveTab(item, toGroup: model.tabGroups.groups[groupIndex].id, atIndexAmongOthers: index)
        case .moveToNewGroup(let item): model.moveTabToNewGroup(item)
        case .followAnotherProject:
            projectIndex = 1 - projectIndex
            model.follow(Self.projects[projectIndex], hostIsDisconnected: false)
        }
    }

    private func invariantFailures(of model: ProjectFilesPanelModel) -> [String] {
        let tabGroups = model.tabGroups
        let groups = tabGroups.groups
        var failures: [String] = []
        let items = groups.flatMap(\.items)
        if !(1...FilesPanelTabGroups.maximumGroupCount).contains(groups.count) { failures.append("\(groups.count) groups") }
        if Set(groups.map(\.id)).count != groups.count { failures.append("repeated group IDs") }
        if items.filter({ $0 == .files }).count != 1 { failures.append("Files isn't there once") }
        if items.filter({ $0 == .changes }).count != 1 { failures.append("Changes isn't there once") }
        if Set(items).count != items.count { failures.append("a tab is open twice") }
        for group in groups {
            if group.items.isEmpty { failures.append("an empty group") }
            if !group.items.contains(group.selectedItem) { failures.append("group \(group.id) selects a tab it doesn't hold") }
            if let previewFile = group.previewFile, !group.files.contains(previewFile) {
                failures.append("group \(group.id) previews a file it doesn't hold")
            }
            let shownFile = model.preview(in: group.id).file
            if let selectedFile = group.selectedFile, shownFile != selectedFile {
                failures.append("group \(group.id) shows \(shownFile?.name ?? "nothing") for \(selectedFile.name)")
            }
            if group.selectedFile == nil, let shownFile, !group.files.contains(shownFile) {
                failures.append("group \(group.id) still shows closed \(shownFile.name)")
            }
        }
        if !groups.contains(where: { $0.id == tabGroups.fileGroup.id }) { failures.append("files open in a missing group") }
        let arrangement = tabGroups.arrangement
        if !arrangement.isValid { failures.append("invalid arrangement \(arrangement.rawValue)") }
        if FilesPanelTabArrangement(rawValue: arrangement.rawValue) != arrangement { failures.append("arrangement doesn't round trip") }
        let restored = FilesPanelTabGroups(arrangement: arrangement).arrangement
        if restored.groups.map(\.tabs) != arrangement.groups.map(\.tabs) { failures.append("restoring moves Files or Changes") }
        if FilesPanelTabGroups(arrangement: restored).arrangement != restored { failures.append("restoring twice differs") }
        return failures
    }

    private func postconditionFailures(of step: Step, before: [FilesPanelTabGroup], after tabGroups: FilesPanelTabGroups) -> [String] {
        let groups = tabGroups.groups
        let openFilesBefore = Set(before.flatMap(\.files))
        func group(holding item: FilesPanelTabItem) -> FilesPanelTabGroup? { groups.first { $0.items.contains(item) } }
        switch step {
        case .open(let file, let keepsOpen):
            guard let group = group(holding: .file(file)) else { return ["\(file.name) didn't open"] }
            if group.selectedFile != file { return ["\(file.name) opened without being selected"] }
            if keepsOpen, group.isPreview(file) { return ["\(file.name) opened kept but shows as a preview"] }
            if !keepsOpen, !openFilesBefore.contains(file), !group.isPreview(file) { return ["\(file.name) opened as kept"] }
        case .close(let file):
            if group(holding: .file(file)) != nil { return ["\(file.name) stayed open"] }
        case .closeOthers(let file):
            if openFilesBefore.contains(file), group(holding: .file(file))?.files != [file] { return ["other files stayed"] }
        case .closeAfter(let file):
            if let group = group(holding: .file(file)), !group.filesAfter(file).isEmpty { return ["files to the right stayed"] }
        case .closeGroup(let file):
            if let beforeGroup = before.first(where: { $0.items.contains(.file(file)) }),
                let afterGroup = groups.first(where: { $0.id == beforeGroup.id }), !afterGroup.files.isEmpty
            {
                return ["the group kept files"]
            }
        case .move(let item, let groupIndex, _):
            let targetID = before[groupIndex].id
            if let target = groups.first(where: { $0.id == targetID }), !(target.items.contains(item) && target.selectedItem == item) {
                return ["\(Step.name(item)) didn't land selected in group \(targetID)"]
            }
        case .moveToNewGroup(let item):
            let source = before.first { $0.items.contains(item) }
            let canSplit = before.count < FilesPanelTabGroups.maximumGroupCount && (source?.items.count ?? 0) > 1
            if canSplit != (groups.count == before.count + 1) { return ["split \(canSplit ? "didn't happen" : "happened anyway")"] }
            if canSplit, let sourceIndex = before.firstIndex(where: { $0.items.contains(item) }),
                groups[sourceIndex + 1].items != [item]
            {
                return ["the new group isn't just \(Step.name(item)) right below its group"]
            }
        case .followAnotherProject:
            if !groups.allSatisfy(\.files.isEmpty) { return ["files stayed open in another project"] }
        case .keepOpen(let file):
            if groups.contains(where: { $0.isPreview(file) }) { return ["\(file.name) stayed a preview"] }
        case .select:
            break
        }
        let itemCountChange = groups.flatMap(\.items).count - before.flatMap(\.items).count
        switch step {
        case .open: if itemCountChange > 1 { return ["opening added \(itemCountChange) tabs"] }
        case .close, .closeOthers, .closeAfter, .closeGroup, .followAnotherProject:
            if itemCountChange > 0 { return ["closing added tabs"] }
        default: if itemCountChange != 0 { return ["\(step) changed the tab count by \(itemCountChange)"] }
        }
        return []
    }
}
