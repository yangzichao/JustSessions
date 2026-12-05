import SwiftUI

struct FilesPanelFileListToggle: View {
    @Binding var showsFileList: Bool
    let fits: Bool

    private var isFileListShown: Bool { showsFileList && fits }

    private var label: LocalizedStringKey {
        isFileListShown ? "Hide the file list" : "Show the file list"
    }

    var body: some View {
        Button {
            showsFileList.toggle()
        } label: {
            Image(systemName: "sidebar.squares.right")
                .font(ThemeFont.glyph(.control))
                .foregroundStyle(
                    isFileListShown ? AnyShapeStyle(ThemePalette.ink) : AnyShapeStyle(ThemePalette.secondaryText)
                )
                .frame(width: InterfaceScale.points(24), height: InterfaceScale.points(24))
                .contentShape(Rectangle())
        }
        .buttonStyle(ThemePlainButtonStyle())
        .disabled(!fits)
        .helpTag(fits ? Text(label) : Text("Widen the panel to show the file list beside the file"))
        .accessibilityLabel(Text(label))
        .accessibilityIdentifier("filePreview.fileListToggle")
    }
}
