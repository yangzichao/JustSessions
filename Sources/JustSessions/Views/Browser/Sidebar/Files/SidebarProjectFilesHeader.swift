import SwiftUI

struct SidebarProjectFilesHeader: View {
    let store: ConversationStore
    let browser: ProjectFileBrowser
    let onChooseProject: (ProjectLocation) -> Void

    private var projectSections: [HostProjectSection] {
        HostProjectSection.sections(hosts: store.hosts, projects: store.sidebarProjectGroups).filter { !$0.projects.isEmpty }
    }

    var body: some View {
        HStack(spacing: 4) {
            projectMenu
            Spacer(minLength: 4)
            if browser.project != nil {
                Button {
                    browser.refresh()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .frame(width: InterfaceScale.points(24), height: InterfaceScale.points(24))
                        .contentShape(Rectangle())
                }
                .buttonStyle(ThemePlainButtonStyle())
                .foregroundStyle(ThemePalette.secondaryText)
                .disabled(browser.isHostDisconnected)
                .help("Refresh files")
                .accessibilityLabel("Refresh files")
            }
        }
        .padding(.leading, 6)
        .padding(.trailing, 8)
        .padding(.top, 6)
    }

    private var projectMenu: some View {
        Menu {
            ForEach(projectSections) { section in
                Section {
                    ForEach(section.projects) { project in
                        Button {
                            onChooseProject(project.location)
                        } label: {
                            Text(verbatim: project.displayName)
                        }
                    }
                } header: {
                    if section.host == .thisMac { Text("This Mac") } else { Text(verbatim: section.host.displayName) }
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "folder")
                if let project = browser.project {
                    Text(verbatim: store.projectDisplayName(forProjectPath: project.key))
                        .font(ThemeFont.callout.weight(.semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)
                } else {
                    Text("Choose a project")
                        .font(ThemeFont.callout)
                }
                Image(systemName: "chevron.up.chevron.down")
                    .font(ThemeFont.glyph(.small, weight: .semibold))
                    .foregroundStyle(ThemePalette.secondaryText)
            }
            .padding(.horizontal, 6)
            .frame(height: InterfaceScale.points(24))
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(ThemePlainButtonStyle())
        .fixedSize(horizontal: false, vertical: true)
        .help(browser.project.map { Text(verbatim: $0.copyablePath) } ?? Text("Choose a project"))
        .accessibilityLabel("Project whose files show")
        .accessibilityValue(Text(verbatim: browser.project.map { store.projectDisplayName(forProjectPath: $0.key) } ?? ""))
        .accessibilityIdentifier("sidebar.files.project")
    }
}
