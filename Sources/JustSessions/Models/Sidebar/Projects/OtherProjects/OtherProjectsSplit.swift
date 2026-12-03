import Foundation

struct OtherProjectsSplit {
    static let mostProjectsListedWithoutOtherProjects = 30

    let listedProjects: [ProjectConversationGroup]
    let otherProjects: [ProjectConversationGroup]

    init(projectsOnOneHost projects: [ProjectConversationGroup], isUsed: ((ProjectConversationGroup) -> Bool)?) {
        guard let isUsed, projects.count > Self.mostProjectsListedWithoutOtherProjects else {
            listedProjects = projects
            otherProjects = []
            return
        }
        let used = projects.filter(isUsed)
        let unused = projects.filter { !isUsed($0) }
        guard unused.count > 1 else {
            listedProjects = projects
            otherProjects = []
            return
        }
        listedProjects = used
        otherProjects = unused
    }
}
