import Foundation

enum HostProjectListRow: Identifiable {
    case project(ProjectConversationGroup)
    case otherProjects(host: SessionHost, projectCount: Int)

    var id: SidebarRowID {
        switch self {
        case .project(let project): .project(path: project.id)
        case .otherProjects(let host, _): .otherProjects(host: host)
        }
    }
}
