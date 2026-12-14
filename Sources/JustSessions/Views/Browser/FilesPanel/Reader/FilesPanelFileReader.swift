import SwiftUI

struct FilesPanelFileReader: View {
    let store: ConversationStore
    let browser: ProjectFileBrowser
    let preview: ProjectFilePreviewModel
    let scrollPlaces: FilesPanelScrollPlaces
    let canShowFileList: Bool
    @Binding var searchText: String
    let onOpenFile: (ProjectFileReference) -> Void
    let onKeepFileOpen: (ProjectFileReference) -> Void

    @AppStorage("filesPanelShowsFileListBesideFile") private var showsFileList = true
    @AppStorage("filesPanelFileListWidth") private var savedFileListWidth = Double(FilesPanelFileListColumn.defaultWidth)
    @State private var draggingFileListWidth: CGFloat?

    var body: some View {
        GeometryReader { geometry in
            let readerWidth = geometry.size.width
            let fits = FilesPanelFileListColumn.fits(inReaderWidth: readerWidth)
            let fileListWidth = FilesPanelFileListColumn.width(
                saved: draggingFileListWidth ?? CGFloat(savedFileListWidth), inReaderWidth: readerWidth)

            HStack(spacing: 0) {
                ProjectFilePreviewPane(store: store, preview: preview, scrollPlaces: scrollPlaces) {
                    if canShowFileList {
                        FilesPanelFileListToggle(showsFileList: $showsFileList, fits: fits)
                    }
                }
                if showsFileList, fits, canShowFileList {
                    Rectangle()
                        .fill(ThemePalette.hairline)
                        .frame(width: FilesPanelFileListColumn.dividerWidth)
                    FilesPanelFileList(
                        store: store, browser: browser, shownFile: preview.file, scrollPlaces: scrollPlaces,
                        searchText: $searchText, onOpenFile: onOpenFile, onKeepFileOpen: onKeepFileOpen
                    )
                    .frame(width: fileListWidth)
                    .background(ThemePalette.sidebarSurface)
                }
            }
            .overlay(alignment: .topTrailing) {
                if showsFileList, fits, canShowFileList {
                    ColumnResizeHandle(
                        resizedColumn: .trailing,
                        accessibilityLabel: "File list width",
                        width: fileListWidth,
                        minimumWidth: FilesPanelFileListColumn.minimumWidth,
                        maximumWidth: FilesPanelFileListColumn.maximumWidth(inReaderWidth: readerWidth),
                        onChange: { draggingFileListWidth = $0 },
                        onCommit: { newWidth in
                            savedFileListWidth = Double(newWidth)
                            draggingFileListWidth = nil
                        }
                    )
                    .padding(.trailing, fileListWidth + FilesPanelFileListColumn.dividerWidth - ColumnResizeHandle.grabAreaWidth / 2)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filesPanel.reader")
    }
}
