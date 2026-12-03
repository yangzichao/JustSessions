import Foundation

struct HostProjectSection: Identifiable {
    let host: SessionHost
    let projects: [ProjectConversationGroup]
    let listedProjects: [ProjectConversationGroup]
    let otherProjects: [ProjectConversationGroup]

    init(host: SessionHost, projects: [ProjectConversationGroup], projectUse: ProjectUse? = nil) {
        self.host = host
        self.projects = projects
        let split = OtherProjectsSplit(projectsOnOneHost: projects, isUsed: projectUse.map { use in use.isUsed })
        listedProjects = split.listedProjects
        otherProjects = split.otherProjects
    }

    var id: SessionHost { host }

    func visibleProjects(showingOtherProjects: Bool) -> [ProjectConversationGroup] {
        showingOtherProjects ? listedProjects + otherProjects : listedProjects
    }

    static func sections(
        hosts: [SessionHost],
        projects: [ProjectConversationGroup],
        projectUse: ProjectUse? = nil
    ) -> [HostProjectSection] {
        let projectsByHost = Dictionary(grouping: projects, by: \.host)
        return hosts.map { HostProjectSection(host: $0, projects: projectsByHost[$0] ?? [], projectUse: projectUse) }
    }
}
