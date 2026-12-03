import Foundation
import Testing

@testable import JustSessions

struct OtherProjectsSplitTests {
    @Test func aHostWithThirtyProjectsListsEveryOne() {
        let projects = projects(count: OtherProjectsSplit.mostProjectsListedWithoutOtherProjects)

        let split = OtherProjectsSplit(projectsOnOneHost: projects, isUsed: { _ in false })

        #expect(split.listedProjects.map(\.id) == projects.map(\.id))
        #expect(split.otherProjects.isEmpty)
    }

    @Test func pastThirtyProjectsTheUnusedOnesGoUnderOtherProjectsInTheirOrder() {
        let projects = projects(count: 40)
        let usedProjectIDs: Set = [projects[3].id, projects[17].id]

        let split = OtherProjectsSplit(projectsOnOneHost: projects, isUsed: { usedProjectIDs.contains($0.id) })

        #expect(split.listedProjects.map(\.id) == [projects[3].id, projects[17].id])
        #expect(split.otherProjects.map(\.id) == projects.map(\.id).filter { !usedProjectIDs.contains($0) })
    }

    @Test func aHostWithNoUsedProjectsPutsThemAllUnderOtherProjects() {
        let projects = projects(count: 31)

        let split = OtherProjectsSplit(projectsOnOneHost: projects, isUsed: { _ in false })

        #expect(split.listedProjects.isEmpty)
        #expect(split.otherProjects.map(\.id) == projects.map(\.id))
    }

    @Test func oneUnusedProjectIsListedRatherThanFoldedAwayAlone() {
        let projects = projects(count: 31)
        let unusedProjectID = projects[30].id

        let split = OtherProjectsSplit(projectsOnOneHost: projects, isUsed: { $0.id != unusedProjectID })

        #expect(split.listedProjects.map(\.id) == projects.map(\.id))
        #expect(split.otherProjects.isEmpty)
    }

    @Test func aSearchOrStatusFilterListsEveryProject() {
        let projects = projects(count: 40)

        let split = OtherProjectsSplit(projectsOnOneHost: projects, isUsed: nil)

        #expect(split.listedProjects.map(\.id) == projects.map(\.id))
        #expect(split.otherProjects.isEmpty)
    }

    @Test func eachHostExpandsItsOtherProjectsOnItsOwn() {
        var expansion = OtherProjectsExpansion()

        expansion.toggle(on: .ssh("devbox"))

        #expect(expansion.isExpanded(on: .ssh("devbox")))
        #expect(!expansion.isExpanded(on: .thisMac))
        expansion.toggle(on: .ssh("devbox"))
        #expect(!expansion.isExpanded(on: .ssh("devbox")))
        expansion.expand(on: .thisMac)
        expansion.expand(on: .thisMac)
        #expect(expansion.isExpanded(on: .thisMac))
    }

    private func projects(count: Int) -> [ProjectConversationGroup] {
        (0..<count).map { index in
            ProjectConversationGroup(
                projectPath: "/work/generated-\(index)",
                displayName: "generated-\(index)",
                pinnedPlace: nil,
                conversations: [],
                pendingNewSessions: []
            )
        }
    }
}
