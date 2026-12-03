import Testing

@testable import JustSessions

struct ProjectFileDiffLineNumbersTests {
    private func lineNumbers(_ lines: [ProjectFileDiff.Line]) -> [[Int?]] {
        ProjectFileDiff(lines: lines, isBinary: false, isTruncated: false).lineNumbers.map { [$0.old, $0.new] }
    }

    @Test func contextLinesCountOnBothSidesRemovedOnTheOldAndAddedOnTheNewFromEachHunksStart() {
        let numbers = lineNumbers([
            .hunk("@@ -8,4 +8,5 @@ struct Model {"),
            .context("let name: String"),
            .removed("var count = 0"),
            .added("var count = 1"),
            .added("var isOn = false"),
            .context("}"),
            .hunk("@@ -98,2 +99,1 @@"),
            .context("func end() {}"),
            .removed("// gone"),
            .note(#"\ No newline at end of file"#),
        ])

        #expect(
            numbers == [
                [nil, nil], [8, 8], [9, nil], [nil, 9], [nil, 10], [10, 11],
                [nil, nil], [98, 99], [99, nil], [nil, nil],
            ])
    }

    @Test func aHunkOfOneLineLeavesItsCountOut() {
        #expect(lineNumbers([.hunk("@@ -3 +3 @@"), .removed("a"), .added("b")]) == [[nil, nil], [3, nil], [nil, 3]])
    }

    @Test func aNewFilesLinesCountFromOne() {
        #expect(lineNumbers([.hunk("@@ -0,0 +1,2 @@"), .added("a"), .added("b")]) == [[nil, nil], [nil, 1], [nil, 2]])
    }

    @Test func aHunkWhoseStartCantBeReadHasNoNumbersUntilTheNextHunk() {
        let numbers = lineNumbers([
            .hunk("@@@ -1,2 -1,2 +1,3 @@@"),
            .context("a"),
            .hunk("@@ -5,1 +6,1 @@"),
            .context("b"),
        ])

        #expect(numbers == [[nil, nil], [nil, nil], [nil, nil], [5, 6]])
    }

    @Test func aHunkHeaderGivesTheOldAndNewFirstLines() {
        func firstLines(_ header: String) -> [Int]? {
            ProjectFileDiffHunkStart(header: header).map { [$0.oldLine, $0.newLine] }
        }

        #expect(firstLines("@@ -12,7 +14,9 @@ func a()") == [12, 14])
        #expect(firstLines("@@ -1 +1 @@") == [1, 1])
        #expect(firstLines("@@@ -1,2 -1,2 +1,3 @@@") == nil)
        #expect(firstLines("Binary files differ") == nil)
    }

    @Test func anyHunkHeaderGivesTheFirstLinesGitsPatternReads() {
        var generator = SeededRandomNumberGenerator(seed: 0x4855_4E4B)
        let parts = [
            ["@@ -", "@@ -", "@@ -", "@@ -", "@@-", "@@@ -", "@ -", ""],
            ["0", "1", "42", "8191", "99999999999999999999", "", "x"],
            ["", ",3", ",0", ",", ",x", ",99999999999999999999"],
            [" +", " +", " +", " +", "+", " -", "  +", " + "],
            ["1", "9", "100", "99999999999999999999", "", "-1"],
            [" @@", "", " @@ func a()", ",2 @@", "\n@@"],
        ]
        var readCount = 0
        for _ in 0..<10_000 {
            let header = parts.map { $0.randomElement(using: &generator)! }.joined()
            let expected = header.firstMatch(of: /^@@ -(\d+)(?:,\d+)? \+(\d+)/).flatMap { match in
                Int(match.output.1).flatMap { oldLine in Int(match.output.2).map { [oldLine, $0] } }
            }

            #expect(ProjectFileDiffHunkStart(header: header).map { [$0.oldLine, $0.newLine] } == expected, "\(header)")
            if expected != nil { readCount += 1 }
        }

        #expect(readCount > 300)
    }
}
