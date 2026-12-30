import Foundation
import Testing

@testable import JustSessions

struct JumpPaletteResultsTests {
    private static func item(
        _ title: String, target: JumpPaletteItem.Target? = nil, project: String = "app", details: [String] = []
    ) -> JumpPaletteItem {
        JumpPaletteItem(
            target: target ?? .conversation(title), title: title, provider: .claude, projectName: project, hostName: nil,
            searchableText: JumpPaletteSearchableText(title: title, projectName: project, details: details))
    }

    private static func titles(_ items: JumpPaletteItems, _ typedText: String) -> [String] {
        JumpPaletteResults(of: items, matching: typedText).items.map(\.title)
    }

    @Test func beforeTypingListsWhatWaitsThenTabsThenRecentSessions() {
        let items = JumpPaletteItems(
            waitingForYou: [Self.item("waits")], openTabs: [Self.item("tab")], tabsOnScreen: [Self.item("shown")],
            sessions: (1...20).map { Self.item("session \($0)") }, projects: [Self.item("project")])

        let results = JumpPaletteResults(of: items, matching: "  ")

        #expect(results.sections.map(\.kind) == [.waitingForYou, .openTabs, .recentSessions])
        #expect(results.items.map(\.title) == ["waits", "tab"] + (1...8).map { "session \($0)" })
    }

    @Test func leavesOutSectionsWithNothingToShow() {
        let results = JumpPaletteResults(of: JumpPaletteItems(sessions: [Self.item("only")]), matching: "")
        #expect(results.sections.map(\.kind) == [.recentSessions])
        #expect(JumpPaletteResults(of: JumpPaletteItems(sessions: [Self.item("only")]), matching: "x").sections.isEmpty)
    }

    @Test func titleMatchesComeBeforeProjectNamesAndDetails() {
        let items = JumpPaletteItems(sessions: [
            Self.item("by path", details: ["/work/parser"]),
            Self.item("by project", project: "parser"),
            Self.item("reparser"),
            Self.item("new parser"),
            Self.item("Parser rewrite"),
        ])
        #expect(Self.titles(items, "parser") == ["Parser rewrite", "new parser", "reparser", "by project", "by path"])
    }

    @Test func everyWordMustMatchSomewhereInAnyOrder() {
        let items = JumpPaletteItems(sessions: [
            Self.item("Fix login", project: "website", details: ["Codex", "devbox"]),
            Self.item("Fix colors", project: "website"),
        ])
        #expect(Self.titles(items, "website fix") == ["Fix login", "Fix colors"])
        #expect(Self.titles(items, "fix codex devbox") == ["Fix login"])
        #expect(Self.titles(items, "fix codex colors").isEmpty)
    }

    @Test func ignoresCaseAccentsAndWidth() {
        let items = JumpPaletteItems(sessions: [Self.item("Résumé ＡＰＩ"), Self.item("修复登录")])
        #expect(Self.titles(items, "resume api") == ["Résumé ＡＰＩ"])
        #expect(Self.titles(items, "登录") == ["修复登录"])
    }

    @Test func equalMatchesKeepTheirOrder() {
        let items = JumpPaletteItems(
            waitingForYou: [Self.item("build c")], openTabs: [Self.item("build b")], tabsOnScreen: [Self.item("build shown")],
            sessions: [Self.item("build a")], projects: [Self.item("build", target: .project("/build"))])
        #expect(Self.titles(items, "bui") == ["build c", "build b", "build shown", "build a", "build"])
    }

    @Test func aWholeTitleComesFirst() {
        let items = JumpPaletteItems(
            sessions: [Self.item("website colors")], projects: [Self.item("Website", target: .project("/website"))])
        #expect(Self.titles(items, "website") == ["Website", "website colors"])
    }

    @Test func aWordInsideAnotherStillFindsTheLaterWordStart() {
        let items = JumpPaletteItems(sessions: [Self.item("unmapped"), Self.item("unmap the map")])
        #expect(Self.titles(items, "map") == ["unmap the map", "unmapped"])
    }
}
