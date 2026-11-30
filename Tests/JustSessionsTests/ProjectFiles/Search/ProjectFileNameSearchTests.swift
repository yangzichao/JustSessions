import Foundation
import Testing

@testable import JustSessions

struct ProjectFileNameSearchTests {
    private func searchBothWays(_ query: String, in project: ProjectFilesFixture) throws -> [ProjectFileNameSearchResults] {
        [
            try ThisMacProjectFileNameSearch.results(forFilesNamedLike: query, in: project.path),
            try RemoteProjectFileNameSearch.results(
                forFilesNamedLike: query, in: project.path, on: "devbox", runner: ProjectFilesFixture.localShellRunner),
        ]
    }

    @Test func filesMatchByPartOfTheNameIgnoringCaseAndSkipDependencyAndGitFolders() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        try project.write("", to: "docs/Guide.md")
        try project.write("", to: "README.md")
        try project.write("", to: "guides/notes.txt")
        try project.write("", to: "node_modules/pkg/guide.js")
        try project.write("", to: ".git/guide")

        for results in try searchBothWays("guide", in: project) {
            #expect(results.matches == [ProjectFileEntry(name: "Guide.md", path: project.path + "/docs/Guide.md", isFolder: false)])
            #expect(!results.hasMoreMatches)
        }
    }

    @Test func patternCharactersInTheQueryMatchThemselves() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        try project.write("", to: "a*b.txt")
        try project.write("", to: "ab.txt")
        try project.write("", to: "[x].md")
        try project.write("", to: "x.md")

        for results in try searchBothWays("*", in: project) {
            #expect(results.matches.map(\.name) == ["a*b.txt"])
        }
        for results in try searchBothWays("[x]", in: project) {
            #expect(results.matches.map(\.name) == ["[x].md"])
        }
        #expect(RemoteProjectFileNameSearch.namePattern(for: #"a*b?[c]\"#) == #"*a\*b\?\[c\]\\*"#)
    }

    @Test func aSearchListsTheFirstMatchesAndSaysThereAreMore() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        for index in 0...ProjectFileNameSearchResults.matchLimit + 4 {
            try project.write("", to: "log-\(index).txt")
        }

        for results in try searchBothWays("log", in: project) {
            #expect(results.matches.count == ProjectFileNameSearchResults.matchLimit)
            #expect(results.hasMoreMatches)
        }
    }

    @Test func matchesSortByPathAsFinderDoes() {
        let results = ProjectFileNameSearchResults(
            query: "a",
            foundMatches: [
                ProjectFileEntry(name: "a10.md", path: "/p/a10.md", isFolder: false),
                ProjectFileEntry(name: "a2.md", path: "/p/a2.md", isFolder: false),
                ProjectFileEntry(name: "a.md", path: "/p/Docs/a.md", isFolder: false),
            ])

        #expect(results.matches.map(\.path) == ["/p/a2.md", "/p/a10.md", "/p/Docs/a.md"])
    }

    @Test func aMissingProjectFolderIsReportedAsMissing() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let missingPath = project.path + "/gone"

        #expect(throws: ProjectFolderListingError.missingFolder(missingPath)) {
            try ThisMacProjectFileNameSearch.results(forFilesNamedLike: "a", in: missingPath)
        }
        #expect(throws: ProjectFolderListingError.missingFolder(missingPath)) {
            try RemoteProjectFileNameSearch.results(
                forFilesNamedLike: "a", in: missingPath, on: "devbox", runner: ProjectFilesFixture.localShellRunner)
        }
    }
}
