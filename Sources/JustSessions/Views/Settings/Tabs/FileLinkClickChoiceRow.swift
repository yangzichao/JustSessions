import SwiftUI

struct FileLinkClickChoiceRow: View {
    @ObservedObject var fileLinkClickSettingsStore: FileLinkClickSettingsStore
    @ObservedObject var editorStore: ExternalEditorStore

    var body: some View {
        SettingsRow(
            "When you ⌘-click a file",
            help: SettingsRowHelp(
                title: "File links",
                explanation:
                    "The Files panel shows code and text, Markdown, images, PDFs, and other files Quick Look can show, and plays audio and video. A web address always opens in your browser, and a folder in the Finder. An editor opens text files, such as code and Markdown, at the printed line when it's VS Code or an editor built on it; images, PDFs, and other files open in their default app. Right-click a link for every choice.",
                accessibilityIdentifier: "settings.help.fileLinks"
            )
        ) {
            Picker(
                "When you ⌘-click a file",
                selection: Binding(
                    get: { shownChoice },
                    set: { fileLinkClickSettingsStore.setChoice($0) }
                )
            ) {
                Text("Preview in the Files panel").tag(FileLinkClickChoice.filesPanel)
                Text("Open in its default app").tag(FileLinkClickChoice.defaultApp)
                Text("Ask each time").tag(FileLinkClickChoice.askEachTime)
                if !editors.isEmpty {
                    Divider()
                    ForEach(editors) { editor in
                        Text("Open in \(editor.name)").tag(FileLinkClickChoice.editor(name: editor.name))
                    }
                }
            }
            .labelsHidden()
            .fixedSize()
            .accessibilityIdentifier("settings.fileLinkClickChoice")
        }
    }

    private var editors: [InstalledExternalEditor] {
        editorStore.editors(opening: .thisMac)
    }

    private var shownChoice: FileLinkClickChoice {
        let choice = fileLinkClickSettingsStore.choice
        guard case .editor(let name) = choice else { return choice }
        return editors.contains { $0.name == name } ? choice : .defaultApp
    }
}
