import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct TabBarTrailingClearanceTests {
    private static let barWidth: CGFloat = 900
    private static let filesToggleClearance: CGFloat = 36

    @Test func tabsStopShortOfTheFilesToggleOnlyWhenTheBarLeavesItRoom() async throws {
        let edgeWithoutClearance = try await trailingEdgeOfSixTabs(trailingClearance: 0)
        let edgeWithClearance = try await trailingEdgeOfSixTabs(trailingClearance: Self.filesToggleClearance)

        #expect(edgeWithoutClearance > Self.barWidth - Self.filesToggleClearance)
        #expect(edgeWithClearance <= Self.barWidth - Self.filesToggleClearance)
    }

    private func trailingEdgeOfSixTabs(trailingClearance: CGFloat) async throws -> CGFloat {
        let settings = try IsolatedUserDefaults()
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let tabs = (0..<6).map { _ in openTab(in: "/tmp/app", store: store) }
        let fixture = ThemeSurfaceRenderingFixture(
            content: AnyView(
                WorkspaceTabBar(
                    store: store, leadingClearance: 0, trailingClearance: trailingClearance, onRenameConversation: { _ in },
                    onNewSession: {}, onCloseTerminal: { _ in }, onDeleteConversation: { _ in }, onCloseTabGroup: { _, _ in }
                )
                .frame(width: Self.barWidth)),
            size: CGSize(width: Self.barWidth, height: WorkspaceTabMetrics.topInset + WorkspaceTabMetrics.height),
            colorScheme: .light
        )
        defer {
            fixture.close()
            store.closeAllTerminals()
            settings.removeSuite()
        }
        let groupKey = try #require(tabs.first?.projectDirectoryKey)

        var trailingEdges: [CGFloat] = []
        let deadline = ContinuousClock.now + .seconds(60)
        while ContinuousClock.now < deadline {
            _ = try await fixture.capture(named: "tab-bar-trailing-clearance-\(Int(trailingClearance))")
            guard let span = TabDragBetweenWindows.shared.layouts.layout(of: store).groupSpans[groupKey] else { continue }
            trailingEdges.append(span.minX + span.width)
            if trailingEdges.count >= 2, trailingEdges.suffix(2).allSatisfy({ $0 == trailingEdges.last }) { break }
        }
        return try #require(trailingEdges.last)
    }

    private func openTab(in projectPath: String, store: ConversationStore) -> TerminalSession {
        let tab = TerminalSession(
            engine: .swiftTerm,
            conversation: nil, provider: .claude, projectPath: projectPath, action: .resume, displayTitle: "Tab",
            command: NativeCLICommand(executablePath: "/usr/bin/true", arguments: [], workingDirectory: projectPath, environment: [])
        )
        store.openTerminal(tab)
        return tab
    }
}
