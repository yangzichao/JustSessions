import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct FilesPanelHeaderPressTests {
    private static let panelWidth: CGFloat = 360
    private static let toggleTrailingInset: CGFloat = 8
    private static let headerButtonWidth: CGFloat = 24
    private static let headerButtonSpacing: CGFloat = 6

    @Test func theToggleRefreshAndExpandTakePressesWhileTheRestOfTheHeaderMovesTheWindow() async throws {
        _ = NSApplication.shared
        let settings = try IsolatedUserDefaults()
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let browser = ProjectFileBrowser(lister: FakeProjectFolders([:]).lister, folderWatching: .off)
        browser.show(ProjectLocation(host: .thisMac, path: "/work/app"), hostIsDisconnected: false)
        let row = EnvironmentValues().titleBarRow
        let hostingView = NSHostingView(
            rootView: FilesPanelHeader(store: store, browser: browser, isSidebarHidden: false) {
                FilesPanelExpandButton(isExpanded: .constant(false))
            }
            .overlay(alignment: .topTrailing) {
                FilesPanelToggleButton(isFilesPanelShown: .constant(true))
                    .frame(height: row.height)
                    .padding(.trailing, Self.toggleTrailingInset)
            }
            .frame(width: Self.panelWidth))
        let headerHeight = hostingView.fittingSize.height
        // Borderless, so it can sit far off screen; on screen, so the move zone monitor sees it in a window.
        let window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: -8_000, y: -8_000), size: CGSize(width: Self.panelWidth, height: headerHeight)),
            styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
        window.orderFrontRegardless()
        defer {
            window.close()
            settings.removeSuite()
        }
        for _ in 0..<4 {
            hostingView.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(25))
        }
        let rowMiddle = headerHeight - row.height / 2

        let toggleMiddle = Self.panelWidth - Self.toggleTrailingInset - FilesPanelToggleButton.width / 2
        let expandMiddle = Self.panelWidth - row.trailingControlsWidth - Self.headerButtonWidth / 2
        let refreshMiddle = expandMiddle - Self.headerButtonWidth - Self.headerButtonSpacing
        #expect(try response(toPressAt: CGPoint(x: toggleMiddle, y: rowMiddle), in: window) == .holdWindowStill)
        #expect(try response(toPressAt: CGPoint(x: expandMiddle, y: rowMiddle), in: window) == .holdWindowStill)
        #expect(try response(toPressAt: CGPoint(x: refreshMiddle, y: rowMiddle), in: window) == .holdWindowStill)
        #expect(try response(toPressAt: CGPoint(x: Self.panelWidth / 2, y: rowMiddle), in: window) == .moveWindow)
    }

    private func response(toPressAt point: CGPoint, in window: NSWindow) throws -> WindowMoveZoneMonitor.Response {
        let press = try #require(
            NSEvent.mouseEvent(
                with: .leftMouseDown, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
        return WindowMoveZoneMonitor.shared.response(to: press)
    }
}
