import Foundation

struct OtherProjectsMembership: Equatable {
    private let projectIDsUnderOtherProjects: Set<String>
    private let projectIDsListedAboveOtherProjects: [String]

    init(sections: [HostProjectSection]) {
        let sectionsWithOtherProjects = sections.filter { !$0.otherProjects.isEmpty }
        projectIDsUnderOtherProjects = Set(sectionsWithOtherProjects.flatMap(\.otherProjects).map(\.id))
        projectIDsListedAboveOtherProjects = sectionsWithOtherProjects.flatMap(\.listedProjects).map(\.id)
    }

    func firstProjectMovedOut(since earlier: OtherProjectsMembership) -> String? {
        let movedOut = earlier.projectIDsUnderOtherProjects.subtracting(projectIDsUnderOtherProjects)
        guard !movedOut.isEmpty else { return nil }
        return projectIDsListedAboveOtherProjects.first(where: movedOut.contains)
    }
}
