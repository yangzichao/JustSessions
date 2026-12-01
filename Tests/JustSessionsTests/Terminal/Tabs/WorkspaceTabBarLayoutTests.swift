import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct WorkspaceTabBarLayoutTests {
    private static let windowSize = CGSize(width: 900, height: 500)
    private static let panelWidth: CGFloat = 360
    private static let filesToggleClearance = EnvironmentValues().titleBarRow.trailingControlsWidth
    private static let barHeight = WorkspaceTabMetrics.topInset + WorkspaceTabMetrics.height

    @Test func theTabBarRunsAboveTheFilesPanelAndItsTabsReachPastThePanelsEdge() async throws {
        let settings = try IsolatedUserDefaults()
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let tabs = (0..<4).map { _ in openTab(in: "/tmp/app", store: store) }
        let fixture = ThemeSurfaceRenderingFixture(
            content: AnyView(
                WorkspaceTabBarLayout(
                    store: store, isSidebarHidden: false, onRenameConversation: { _ in }, onNewSession: {}, onCloseTerminal: { _ in },
                    onDeleteConversation: { _ in }, onCloseTabGroup: { _, _ in }
                ) {
                    ResizableFilesPanelLayout(isPanelShown: true) {
                        Color(red: 1, green: 0, blue: 0)
                    } panel: {
                        Color(red: 0, green: 0, blue: 1)
                    }
                }
                .defaultAppStorage(settings.userDefaults)),
            size: Self.windowSize, colorScheme: .light)
        defer {
            fixture.close()
            store.closeAllTerminals()
            settings.removeSuite()
        }
        let groupKey = try #require(tabs.first?.projectDirectoryKey)
        let panelLeadingEdge = Self.windowSize.width - Self.panelWidth

        var span: TabBarLayout.Span?
        var bitmap = try await fixture.capture(named: "workspace-tab-bar-layout")
        let deadline = ContinuousClock.now + .seconds(30)
        while ContinuousClock.now < deadline {
            span = TabDragBetweenWindows.shared.layouts.layout(of: store).groupSpans[groupKey]
            if let span, span.minX + span.width > panelLeadingEdge { break }
            bitmap = try await fixture.capture(named: "workspace-tab-bar-layout")
        }

        let groupSpan = try #require(span)
        let tabsTrailingEdge = groupSpan.minX + groupSpan.width
        #expect(tabsTrailingEdge > panelLeadingEdge)
        #expect(tabsTrailingEdge <= Self.windowSize.width - Self.filesToggleClearance)
        let panelMiddle = panelLeadingEdge + Self.panelWidth / 2
        let panelJustBelowTheBar = try color(in: bitmap, atX: panelMiddle, y: Self.barHeight + 2)
        let terminalJustBelowTheBar = try color(in: bitmap, atX: panelLeadingEdge / 2, y: Self.barHeight + 2)
        #expect(try color(in: bitmap, atX: panelMiddle, y: Self.windowSize.height - 10) == panelJustBelowTheBar)
        #expect(panelJustBelowTheBar != terminalJustBelowTheBar)
        let barAbovePanel = try color(in: bitmap, atX: panelMiddle, y: 2)
        let barAboveTerminal = try color(in: bitmap, atX: panelLeadingEdge / 2, y: 2)
        #expect(barAbovePanel == barAboveTerminal)
        #expect(barAbovePanel != panelJustBelowTheBar)
    }

    private func color(in bitmap: NSBitmapImageRep, atX x: CGFloat, y: CGFloat) throws -> NSColor {
        let pixelsPerPoint = CGFloat(bitmap.pixelsWide) / Self.windowSize.width
        let color = try #require(bitmap.colorAt(x: Int(x * pixelsPerPoint), y: Int(y * pixelsPerPoint)))
        return try #require(color.usingColorSpace(.sRGB))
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
