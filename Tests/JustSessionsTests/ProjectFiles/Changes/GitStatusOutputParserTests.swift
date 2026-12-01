import Testing

@testable import JustSessions

struct GitStatusOutputParserTests {
    private static func output(status: [String], lineCounts: [String], beforeMarker: String = "") -> String {
        beforeMarker + ProjectChangesGitScripts.outputStartMarker + "\n/work/app\n" + status.map { $0 + "\0" }.joined() + "\0"
            + ProjectChangesGitScripts.lineCountsMarker + "\0" + lineCounts.map { $0 + "\0" }.joined()
    }

    @Test func readsEachKindOfChangeWithItsLineCounts() throws {
        let output = Self.output(
            status: [
                "# branch.oid 5c9366eaf7599b7759ca977d9b7ce5bd846505f7",
                "# branch.head main",
                "1 A. N... 000000 100644 100644 0000000000000000000000000000000000000000 19d9cc8584ac2c7dcf57d2680375e80f099dc481 added.txt",
                "1 .M N... 100644 100644 100644 bdc955b7b2e610ad5a72302b139a2e6cb325519a bdc955b7b2e610ad5a72302b139a2e6cb325519a bin.dat",
                "1 .D N... 100644 100644 000000 abaddc0b9edd523c69166a2c9f3a9e31a4c873e3 abaddc0b9edd523c69166a2c9f3a9e31a4c873e3 gone.txt",
                "1 MM N... 100644 100644 100644 de980441c3ab03a8c07dda1ad27b8a11f39deb1e de980441c3ab03a8c07dda1ad27b8a11f39deb1e src/keep me.txt",
                "2 R. N... 100644 100644 100644 587be6b4c3f93f93c489c0111bba5596147a26cb 587be6b4c3f93f93c489c0111bba5596147a26cb R100 new name.txt",
                "old name.txt",
                "u UU N... 100644 100644 100644 100644 1111111111111111111111111111111111111111 2222222222222222222222222222222222222222 3333333333333333333333333333333333333333 both.txt",
                "? sub/new.txt",
            ],
            lineCounts: [
                "1\t0\tadded.txt", "-\t-\tbin.dat", "0\t1\tgone.txt", "2\t1\tsrc/keep me.txt", "0\t0\t", "old name.txt", "new name.txt",
            ])

        let changes = try #require(GitStatusOutputParser.changes(inOutput: output))

        #expect(changes.repositoryPath == "/work/app")
        #expect(changes.branch == .named("main"))
        #expect(changes.ahead == nil)
        #expect(
            changes.changes == [
                ProjectChange(path: "added.txt", kind: .added, lineCounts: .init(added: 1, removed: 0)),
                ProjectChange(path: "bin.dat", kind: .modified, lineCounts: nil),
                ProjectChange(path: "gone.txt", kind: .deleted, lineCounts: .init(added: 0, removed: 1)),
                ProjectChange(path: "src/keep me.txt", kind: .modified, lineCounts: .init(added: 2, removed: 1)),
                ProjectChange(path: "new name.txt", kind: .renamed(from: "old name.txt"), lineCounts: .init(added: 0, removed: 0)),
                ProjectChange(path: "both.txt", kind: .conflicted, lineCounts: nil),
                ProjectChange(path: "sub/new.txt", kind: .untracked, lineCounts: nil),
            ])
        #expect(changes.addedLineCount == 3)
        #expect(changes.removedLineCount == 2)
        #expect(!changes.hasMoreChanges)
    }

    @Test func readsTheUpstreamDistanceADetachedHeadAndARepositoryWithoutCommits() throws {
        let tracking = try #require(
            GitStatusOutputParser.changes(
                inOutput: Self.output(
                    status: ["# branch.oid abc", "# branch.head feature", "# branch.upstream origin/feature", "# branch.ab +3 -1"],
                    lineCounts: [])))
        let detached = try #require(
            GitStatusOutputParser.changes(
                inOutput: Self.output(
                    status: ["# branch.oid 5c9366eaf7599b7759ca977d9b7ce5bd846505f7", "# branch.head (detached)"], lineCounts: [])))
        let unborn = try #require(
            GitStatusOutputParser.changes(
                inOutput: Self.output(status: ["# branch.oid (initial)", "# branch.head main"], lineCounts: [])))

        #expect(tracking.branch == .named("feature"))
        #expect(tracking.ahead == 3)
        #expect(tracking.behind == 1)
        #expect(tracking.changes.isEmpty)
        #expect(detached.branch == .detached(commit: "5c9366e"))
        #expect(unborn.branch == .unborn("main"))
    }

    @Test func linesAShellProfilePrintsBeforeTheMarkerAreIgnored() throws {
        let output = Self.output(
            status: ["# branch.oid abc", "# branch.head main", "? notes.md"], lineCounts: [], beforeMarker: "Welcome!\nlast login\n")

        #expect(try #require(GitStatusOutputParser.changes(inOutput: output)).changes.map(\.path) == ["notes.md"])
    }

    @Test func outputWithoutTheMarkersIsNotRead() {
        #expect(GitStatusOutputParser.changes(inOutput: "sh: git: command not found\n") == nil)
        #expect(
            GitStatusOutputParser.changes(inOutput: ProjectChangesGitScripts.outputStartMarker + "\n/work/app\n# branch.head main\0") == nil
        )
    }

    @Test func manyChangesShowTheFirstThousandAndSaySoAsACutStatusDoes() throws {
        let manyFiles = (0..<1_005).map { "? file\($0).txt" }
        let many = try #require(GitStatusOutputParser.changes(inOutput: Self.output(status: manyFiles, lineCounts: [])))
        let longPath = String(repeating: "a", count: ProjectChangesGitScripts.statusByteLimit)
        let cut =
            ProjectChangesGitScripts.outputStartMarker + "\n/work/app\n# branch.head main\0? kept.txt\0? " + longPath + "\0"
            + ProjectChangesGitScripts.lineCountsMarker + "\0"
        let cutChanges = try #require(GitStatusOutputParser.changes(inOutput: cut))

        #expect(many.changes.count == ProjectChanges.shownChangeLimit)
        #expect(many.hasMoreChanges)
        #expect(cutChanges.changes.map(\.path) == ["kept.txt"])
        #expect(cutChanges.hasMoreChanges)
    }
}
