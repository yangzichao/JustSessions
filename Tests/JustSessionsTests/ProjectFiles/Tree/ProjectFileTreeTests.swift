import Foundation
import Testing

@testable import JustSessions

struct ProjectFileTreeTests {
    private func folder(_ path: String) -> ProjectFileEntry {
        ProjectFileEntry(name: (path as NSString).lastPathComponent, path: path, isFolder: true)
    }

    private func file(_ path: String) -> ProjectFileEntry {
        ProjectFileEntry(name: (path as NSString).lastPathComponent, path: path, isFolder: false)
    }

    @Test func gitAndFinderFilesAreHiddenAndFoldersComeFirstInFinderOrder() {
        let listed = ProjectFileListingRules.listed([
            file("/p/file10.md"), folder("/p/.git"), file("/p/b.txt"), folder("/p/Zeta"), file("/p/.DS_Store"),
            file("/p/file2.md"), folder("/p/a"), file("/p/.env"),
        ])

        #expect(listed.map(\.name) == ["a", "Zeta", ".env", "b.txt", "file2.md", "file10.md"])
    }

    @Test func expandedFoldersShowTheirEntriesBelowThem() {
        var tree = ProjectFileTree(rootPath: "/p")
        tree.setChildren([file("/p/README.md"), folder("/p/src")], of: "/p")
        tree.toggle("/p/src")
        tree.setChildren([file("/p/src/main.swift")], of: "/p/src")

        #expect(tree.rows.map(\.entry.path) == ["/p/src", "/p/src/main.swift", "/p/README.md"])
        #expect(tree.rows.map(\.depth) == [0, 1, 0])
        #expect(tree.rows.map(\.isExpanded) == [true, false, false])
        #expect(tree.shownFolders == ["/p", "/p/src"])
    }

    @Test func aCollapsedFolderKeepsItsListingAndTheFoldersExpandedInside() {
        var tree = ProjectFileTree(rootPath: "/p")
        tree.setChildren([folder("/p/src")], of: "/p")
        tree.toggle("/p/src")
        tree.setChildren([folder("/p/src/lib")], of: "/p/src")
        tree.toggle("/p/src/lib")
        tree.setChildren([file("/p/src/lib/a.swift")], of: "/p/src/lib")

        tree.toggle("/p/src")

        #expect(tree.rows.map(\.entry.path) == ["/p/src"])
        #expect(tree.shownFolders == ["/p"])
        #expect(tree.hasListing(of: "/p/src"))

        tree.toggle("/p/src")

        #expect(tree.rows.map(\.entry.path) == ["/p/src", "/p/src/lib", "/p/src/lib/a.swift"])
    }

    @Test func aFolderGoneFromItsParentForgetsItsListingAndExpansion() {
        var tree = ProjectFileTree(rootPath: "/p")
        tree.setChildren([folder("/p/src"), file("/p/README.md")], of: "/p")
        tree.toggle("/p/src")
        tree.setChildren([folder("/p/src/lib")], of: "/p/src")
        tree.toggle("/p/src/lib")
        tree.setChildren([], of: "/p/src/lib")

        tree.setChildren([file("/p/README.md")], of: "/p")

        #expect(!tree.hasListing(of: "/p/src"))
        #expect(!tree.hasListing(of: "/p/src/lib"))
        #expect(tree.expandedFolders.isEmpty)

        tree.setChildren([folder("/p/src"), file("/p/README.md")], of: "/p")

        #expect(tree.rows.map(\.isExpanded) == [false, false])
    }

    @Test func anEmptyRootIsKnownOnlyOnceListed() {
        var tree = ProjectFileTree(rootPath: "/p")

        #expect(!tree.hasListedRoot)
        #expect(!tree.isRootEmpty)

        tree.setChildren([file("/p/.DS_Store")], of: "/p")

        #expect(tree.hasListedRoot)
        #expect(tree.isRootEmpty)
    }

    @Test func revealingAFileExpandsTheFoldersLeadingToItInsideTheProjectOnly() {
        var tree = ProjectFileTree(rootPath: "/p")

        #expect(tree.expandFolders(leadingTo: "/p/src/lib/main.swift") == ["/p/src", "/p/src/lib"])
        #expect(tree.isExpanded("/p/src") && tree.isExpanded("/p/src/lib"))
        #expect(tree.expandFolders(leadingTo: "/p/README.md").isEmpty)
        #expect(tree.expandFolders(leadingTo: "/elsewhere/notes.md").isEmpty)
        #expect(tree.expandedFolders == ["/p/src", "/p/src/lib"])
    }

    @Test func revealingAFileInAProjectAtTheDisksRootStopsAtTheRoot() {
        var tree = ProjectFileTree(rootPath: "/")

        #expect(tree.expandFolders(leadingTo: "/etc/ssh/sshd_config") == ["/etc", "/etc/ssh"])
        #expect(tree.expandFolders(leadingTo: "/hosts").isEmpty)
    }
}
