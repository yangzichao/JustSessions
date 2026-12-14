import SwiftUI

struct FilesPanelFileListToggle: View {
    @Binding var showsFileList: Bool
    let fits: Bool

    private var isFileListShown: Bool { showsFileList && fits }

    var body: some View {
        FilesPanelHeaderIconButton(
            systemImage: "list.bullet.indent",
            label: isFileListShown ? "Hide the file list" : "Show the file list",
            helpText: fits ? nil : "Widen the panel to show the file list beside the file",
            isOn: isFileListShown
        ) {
            showsFileList.toggle()
        }
        .disabled(!fits)
        .accessibilityIdentifier("filePreview.fileListToggle")
    }
}
