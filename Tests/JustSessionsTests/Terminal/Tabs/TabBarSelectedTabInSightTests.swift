import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct TabBarSelectedTabInSightTests {
    @MainActor @Observable
    final class BarWidth {
        var points: CGFloat = 900
    }

    private struct ResizableTabBar: View {
        let store: ConversationStore
        let barWidth: BarWidth

        var body: some View {
            WorkspaceTabBar(
                store: store, leadingClearance: 0, onRenameConversation: { _ in }, onNewSession: {}, onCloseTerminal: { _ in },
                onDeleteConversation: { _ in }, onCloseTabGroup: { _, _ in }
            )
            .frame(width: barWidth.points)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private static let windowWidth: CGFloat = 900
    private static let fadeWidth = TabBarEdgeFade.maximumWidth

    @Test(arguments: [(selectedIndex: 19, narrowBarWidth: CGFloat(400)), (selectedIndex: 3, narrowBarWidth: CGFloat(200))])
    func theSelectedTabStaysInSightClearOfTheEdgeFadesWhenTheBarNarrows(selectedIndex: Int, narrowBarWidth: CGFloat)
        async throws
    {
        let settings = try IsolatedUserDefaults()
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let tabs = (0..<20).map { _ in openTab(in: "/tmp/app", store: store) }
        let selectedTab = tabs[selectedIndex]
        store.selectTerminal(selectedTab.id)
        let barWidth = BarWidth()
        let fixture = ThemeSurfaceRenderingFixture(
            content: AnyView(ResizableTabBar(store: store, barWidth: barWidth)),
            size: CGSize(width: Self.windowWidth, height: WorkspaceTabMetrics.topInset + WorkspaceTabMetrics.height),
            colorScheme: .light
        )
        defer {
            fixture.close()
            store.closeAllTerminals()
            settings.removeSuite()
        }
        let groupKey = store.tabGroupKey(of: selectedTab)

        let wideSpan = try await settledSpan(of: selectedTab, inGroup: groupKey, store: store, fixture: fixture)
        #expect(wideSpan.minX >= Self.fadeWidth)
        #expect(wideSpan.minX + wideSpan.width <= Self.windowWidth - Self.fadeWidth)

        barWidth.points = narrowBarWidth
        let narrowSpan = try await settledSpan(of: selectedTab, inGroup: groupKey, store: store, fixture: fixture)
        #expect(narrowSpan.minX >= Self.fadeWidth)
        #expect(narrowSpan.minX + narrowSpan.width <= narrowBarWidth - Self.fadeWidth)
    }

    private func settledSpan(
        of tab: TerminalSession, inGroup groupKey: String, store: ConversationStore, fixture: ThemeSurfaceRenderingFixture
    ) async throws -> TabBarLayout.Span {
        var spans: [TabBarLayout.Span] = []
        let deadline = ContinuousClock.now + .seconds(60)
        while ContinuousClock.now < deadline {
            _ = try await fixture.capture(named: "tab-bar-selected-tab-in-sight")
            guard let span = TabDragBetweenWindows.shared.layouts.layout(of: store).span(ofTabs: [tab.id], inGroup: groupKey)
            else { continue }
            spans.append(span)
            if spans.count >= 2, spans.suffix(2).allSatisfy({ $0 == spans.last }) { break }
        }
        return try #require(spans.last)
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
