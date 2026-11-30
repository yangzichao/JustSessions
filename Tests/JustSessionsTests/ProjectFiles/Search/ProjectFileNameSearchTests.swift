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
        for skippedFolder in ProjectFileNameSearchResults.skippedFolderNames {
            try project.write("", to: "\(skippedFolder)/pkg/guide.js")
        }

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

    @Test func matchesListFilesNearTheTopFirstThenByPathAsFinderDoes() {
        let results = ProjectFileNameSearchResults(
            query: "a",
            foundMatches: [
                ProjectFileEntry(name: "a.md", path: "/p/Docs/a.md", isFolder: false),
                ProjectFileEntry(name: "b.md", path: "/p/A/b.md", isFolder: false),
                ProjectFileEntry(name: "a10.md", path: "/p/a10.md", isFolder: false),
                ProjectFileEntry(name: "z.md", path: "/p/A/Z/z.md", isFolder: false),
                ProjectFileEntry(name: "a2.md", path: "/p/a2.md", isFolder: false),
            ])

        #expect(results.matches.map(\.path) == ["/p/a2.md", "/p/a10.md", "/p/A/b.md", "/p/Docs/a.md", "/p/A/Z/z.md"])
    }

    @Test func manyMatchesDeepInTheProjectDoNotHideOneAtTheTop() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        for index in 0...ProjectFileNameSearchResults.matchLimit + 4 {
            try project.write("", to: "Generated/out/Package-\(index).swift")
        }
        try project.write("", to: "Package.swift")

        for results in try searchBothWays("package", in: project) {
            #expect(
                results.matches.first == ProjectFileEntry(name: "Package.swift", path: project.path + "/Package.swift", isFolder: false))
            #expect(results.matches.count == ProjectFileNameSearchResults.matchLimit)
            #expect(results.hasMoreMatches)
        }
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
