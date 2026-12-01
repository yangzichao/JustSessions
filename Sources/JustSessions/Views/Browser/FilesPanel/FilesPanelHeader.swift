import SwiftUI

struct FilesPanelHeader<Accessory: View>: View {
    let store: ConversationStore
    let browser: ProjectFileBrowser
    let isSidebarHidden: Bool
    var refreshLabel: LocalizedStringKey = "Refresh files"
    var onRefresh: (() -> Void)?
    @ViewBuilder let accessory: () -> Accessory

    @Environment(\.titleBarRow) private var titleBarRow

    var body: some View {
        HStack(spacing: 6) {
            if let project = browser.project {
                projectLabel(project)
                Spacer(minLength: 4)
                Button {
                    if let onRefresh { onRefresh() } else { browser.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .frame(width: InterfaceScale.points(24), height: InterfaceScale.points(22))
                        .contentShape(Rectangle())
                }
                .buttonStyle(ThemePlainButtonStyle())
                .windowMoveZoneExclusion()
                .foregroundStyle(ThemePalette.secondaryText)
                .disabled(browser.isHostDisconnected)
                .help(refreshLabel)
                .accessibilityLabel(refreshLabel)
            } else {
                Text("Files")
                    .font(ThemeFont.callout.weight(.semibold))
                    .foregroundStyle(ThemePalette.secondaryText)
                Spacer(minLength: 4)
            }
            accessory()
        }
        .padding(.leading, isSidebarHidden ? titleBarRow.controlsTrailingEdge : 12)
        .padding(.trailing, titleBarRow.trailingControlsWidth)
        .frame(height: titleBarRow.height)
        .padding(.bottom, WorkspaceTabMetrics.topInset)
        .background {
            ZStack(alignment: .bottom) {
                Rectangle().fill(ThemePalette.sidebarSurface)
                ThemeDivider()
            }
        }
        .windowMoveZone()
    }

    private func projectLabel(_ project: ProjectLocation) -> some View {
        HStack(spacing: 5) {
            Image(systemName: "folder")
                .font(ThemeFont.glyph(.control))
                .foregroundStyle(ThemePalette.secondaryText)
            Text(verbatim: store.projectDisplayName(forProjectPath: project.key))
                .font(ThemeFont.callout.weight(.semibold))
                .lineLimit(1)
                .truncationMode(.middle)
            if let destination = project.host.sshDestination {
                Text(verbatim: destination)
                    .font(ThemeFont.detail)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .lineLimit(1)
            }
        }
        .help(Text(verbatim: project.copyablePath))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("filesPanel.project")
    }
}
