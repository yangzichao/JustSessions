import Testing

@testable import JustSessions

struct GitDiffOutputParserTests {
    private static func output(_ diff: String) -> String {
        "profile noise\n" + ProjectChangesGitScripts.outputStartMarker + "\n" + diff
    }

    @Test func readsHunksAndSkipsTheFileHeader() throws {
        let diff = try #require(
            GitDiffOutputParser.diff(
                inOutput: Self.output(
                    """
                    diff --git a/keep.txt b/keep.txt
                    index de98044..a7bc997 100644
                    --- a/keep.txt
                    +++ b/keep.txt
                    @@ -1,3 +1,4 @@
                     a
                    -b
                    +B
                     c
                    +d
                    \\ No newline at end of file

                    """)))

        #expect(
            diff.lines == [
                .hunk("@@ -1,3 +1,4 @@"), .context("a"), .removed("b"), .added("B"), .context("c"), .added("d"),
                .note("\\ No newline at end of file"),
            ])
        #expect(!diff.isBinary)
        #expect(!diff.isTruncated)
    }

    @Test func aWindowsLineEndingStaysOffTheLine() throws {
        let diff = try #require(GitDiffOutputParser.diff(inOutput: Self.output("@@ -1 +1 @@\n-old\r\n+new\r\n")))

        #expect(diff.lines == [.hunk("@@ -1 +1 @@"), .removed("old"), .added("new")])
    }

    @Test func aBinaryFileHasNoLines() throws {
        let diff = try #require(
            GitDiffOutputParser.diff(
                inOutput: Self.output(
                    "diff --git a/bin.dat b/bin.dat\nindex bdc955b..40d36f1 100644\nBinary files a/bin.dat and b/bin.dat differ\n")))

        #expect(diff.isBinary)
        #expect(diff.lines.isEmpty)
    }

    @Test func aDiffPastTheLimitDropsItsCutLastLine() throws {
        let longLine = String(repeating: "x", count: ProjectFileDiff.byteLimit)
        let diff = try #require(GitDiffOutputParser.diff(inOutput: Self.output("@@ -0,0 +1,2 @@\n+first\n+" + longLine)))

        #expect(diff.isTruncated)
        #expect(diff.lines == [.hunk("@@ -0,0 +1,2 @@"), .added("first")])
    }

    @Test func noDiffIsEmptyAndNoMarkerIsUnread() throws {
        #expect(try #require(GitDiffOutputParser.diff(inOutput: Self.output(""))) == .empty)
        #expect(GitDiffOutputParser.diff(inOutput: "fatal: not a git repository\n") == nil)
    }
}
