import AppKit
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct GhosttyWaitingTabSurfaceTests {
    @Test func aWaitingTabHasNoSurfaceUntilItsProcessStarts() async throws {
        let fixture = try GhosttyTabFixture(makesItsSurfaceOnceTheProcessStarts: true)
        defer { fixture.tearDown() }
        try await Task.sleep(for: .milliseconds(200))
        #expect(fixture.view.terminalSurface == nil)

        try await fixture.start(printing: "printf STARTED")

        #expect(fixture.view.terminalSurface != nil)
        try await expectEventually { fixture.screen.contains("STARTED") }
    }

    @Test func itsProcessStartsAtTheGridGhosttyLaidOut() async throws {
        let fixture = try GhosttyTabFixture(size: NSSize(width: 731, height: 457), makesItsSurfaceOnceTheProcessStarts: true)
        defer { fixture.tearDown() }

        try await fixture.start(printing: "true", first: "stty size > first-size")

        let viewport = try #require(fixture.view.viewport)
        let firstSize = try String(contentsOf: fixture.folder.appendingPathComponent("first-size"), encoding: .utf8)
        #expect(firstSize == "\(viewport.rows) \(viewport.columns)\n")
    }

    @Test(arguments: [TerminalAppearanceMode.light, .dark])
    func itAnswersWithTheThemeChosenWhileItWaited(mode: TerminalAppearanceMode) async throws {
        let fixture = try GhosttyTabFixture(mode: mode == .dark ? .light : .dark, makesItsSurfaceOnceTheProcessStarts: true)
        defer { fixture.tearDown() }
        fixture.appearanceStore.setMode(mode)

        try await fixture.start(printing: "printf '\\033[?996n'")

        try await expectEventually { !fixture.receivedInput.isEmpty }
        #expect(fixture.receivedInput == TerminalThemeReporting.report(isDark: mode == .dark))
    }

    @Test func onlyAReopenedTabWaits() throws {
        let waiting = TerminalEngine.ghostty.makeTabTerminalView(frame: .zero, startsOnceShown: true)
        let started = TerminalEngine.ghostty.makeTabTerminalView(frame: .zero)

        #expect((waiting as? GhosttyTabTerminalView)?.controller == nil)
        #expect((started as? GhosttyTabTerminalView)?.controller != nil)
    }
}
