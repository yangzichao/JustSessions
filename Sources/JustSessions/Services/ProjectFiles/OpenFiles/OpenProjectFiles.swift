import Observation

@MainActor
@Observable
final class OpenProjectFiles {
    private(set) var tabs: [OpenProjectFileTab] = []
    private(set) var selectedFile: ProjectFileReference?

    var isEmpty: Bool { tabs.isEmpty }

    func open(_ file: ProjectFileReference, keepsOpen: Bool) {
        if let index = tabs.firstIndex(where: { $0.file == file }) {
            if keepsOpen { tabs[index].isPreview = false }
        } else if !keepsOpen, let previewIndex = tabs.firstIndex(where: \.isPreview) {
            tabs[previewIndex] = OpenProjectFileTab(file: file, isPreview: true)
        } else {
            tabs.append(OpenProjectFileTab(file: file, isPreview: !keepsOpen))
        }
        selectedFile = file
    }

    func keepOpen(_ file: ProjectFileReference) {
        guard let index = tabs.firstIndex(where: { $0.file == file }) else { return }
        tabs[index].isPreview = false
    }

    func select(_ file: ProjectFileReference) {
        guard tabs.contains(where: { $0.file == file }) else { return }
        selectedFile = file
    }

    func close(_ file: ProjectFileReference) {
        guard let index = tabs.firstIndex(where: { $0.file == file }) else { return }
        tabs.remove(at: index)
        if selectedFile == file {
            selectedFile = tabs.indices.contains(index) ? tabs[index].file : tabs.last?.file
        }
    }

    func closeOthers(than file: ProjectFileReference) {
        guard tabs.contains(where: { $0.file == file }) else { return }
        tabs.removeAll { $0.file != file }
        selectedFile = file
    }

    func closeTabs(after file: ProjectFileReference) {
        guard let index = tabs.firstIndex(where: { $0.file == file }) else { return }
        tabs.removeSubrange((index + 1)...)
        if let selectedFile, !tabs.contains(where: { $0.file == selectedFile }) { self.selectedFile = file }
    }

    func closeAll() {
        tabs = []
        selectedFile = nil
    }
}
