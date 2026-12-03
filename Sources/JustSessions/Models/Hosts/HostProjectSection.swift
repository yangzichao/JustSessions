import Foundation

struct HostProjectSection: Identifiable {
    let host: SessionHost
    let projects: [ProjectConversationGroup]
    let listedProjects: [ProjectConversationGroup]
    let otherProjects: [ProjectConversationGroup]
    private let otherProjectIDs: Set<String>
    private let projectIDsMovableIntoOtherProjects: Set<String>

    init(host: SessionHost, projects: [ProjectConversationGroup], projectUse: ProjectUse? = nil) {
        self.host = host
        self.projects = projects
        let split = OtherProjectsSplit(projectsOnOneHost: projects, isUsed: projectUse.map { use in use.isUsed })
        listedProjects = split.listedProjects
        otherProjects = split.otherProjects
        otherProjectIDs = Set(split.otherProjects.map(\.id))
        projectIDsMovableIntoOtherProjects =
            if let projectUse, !split.otherProjects.isEmpty {
                Set(split.listedProjects.filter(projectUse.isListedOnlyByRecordedUse).map(\.id))
            } else {
                []
            }
    }

    var id: SessionHost { host }

    func visibleProjects(showingOtherProjects: Bool) -> [ProjectConversationGroup] {
        showingOtherProjects ? listedProjects + otherProjects : listedProjects
    }

    func otherProjectsMove(forProject projectID: String) -> OtherProjectsMove? {
        if otherProjectIDs.contains(projectID) { return .outOfOtherProjects }
        if projectIDsMovableIntoOtherProjects.contains(projectID) { return .intoOtherProjects }
        return nil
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
