import SwiftUI

struct ProjectFileMenuItems: View {
    let item: ProjectFileReference
    let isFolder: Bool
    let onError: @MainActor (String) -> Void
    @ObservedObject var editorStore: ExternalEditorStore = .shared

    var body: some View {
        if let itemURL = item.fileURLOnThisMac {
            if !isFolder {
                Button("Open", systemImage: "arrow.up.forward.app") {
                    NSWorkspace.shared.open(itemURL)
                }
                .disabled(!LocalFileLinkSafety.canOpen(itemURL))
            }
            openInEditorMenu(itemURL)
            Button("Reveal in Finder", systemImage: "folder") {
                NSWorkspace.shared.activateFileViewerSelecting([itemURL])
            }
            Divider()
        }
        Button("Copy path", systemImage: "doc.on.doc") {
            SessionLocationActions.copyProjectPath(item.copyablePath)
        }
        Button("Copy relative path") {
            SessionLocationActions.copyProjectPath(item.relativePath)
        }
    }

    @ViewBuilder
    private func openInEditorMenu(_ itemURL: URL) -> some View {
        let editors = editorStore.editors(opening: .thisMac)
        if !editors.isEmpty {
            Menu {
                ForEach(editors) { editor in
                    Button {
                        open(itemURL, in: editor)
                    } label: {
                        Label {
                            Text(editor.name)
                        } icon: {
                            Image(nsImage: editor.icon)
                        }
                    }
                }
            } label: {
                Label("Open in", systemImage: "chevron.left.forwardslash.chevron.right")
            }
        }
    }

    private func open(_ itemURL: URL, in editor: InstalledExternalEditor) {
        let localItem = TerminalLinkLocalItem(url: itemURL, kind: isFolder ? .folder : .file)
        let itemName = item.name
        let onError = onError
        Task {
            do {
                try await ExternalEditorFileOpener.open(localItem, in: editor)
            } catch {
                onError(AppLocalization.string("Could not open \(itemName) in \(editor.name): \(error.localizedDescription)"))
            }
        }
    }
}
