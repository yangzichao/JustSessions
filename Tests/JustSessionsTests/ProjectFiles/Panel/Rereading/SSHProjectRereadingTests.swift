import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct SSHProjectRereadingTests {
    @Test func aCLIStoppingInTheShownProjectRereadsItAndOneInAnotherProjectDoesNot() async throws {
        let setup = SSHProjectPanelSetup()
        try await setup.showProjectWithItsSourceFolderAndNotesOpen()
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let window = Self.window(
            showing: Color.clear.modifier(SSHProjectRereading(store: store, panels: ProjectFilesPanels(firstPanel: setup.panel))))
        defer { window.close() }
        try await Self.settle(window)
        let shownProjectKey = try #require(setup.panel.browser.project?.key)

        store.latestProjectCLIStops = ProjectCLIStops(
            sequenceNumber: 1, projectKeys: [ProjectLocation(host: .ssh("devbox"), path: "/srv/other").key])
        try await Self.settle(window)
        #expect(setup.changesReader.changesReads.count == 1)

        setup.panel.rereadSSHProject(after: .windowCameForward)
        try await setup.waitUntilRead()
        store.latestProjectCLIStops = ProjectCLIStops(sequenceNumber: 2, projectKeys: [shownProjectKey])
        try await ProjectFilesWaiting.until { setup.changesReader.changesReads.count == 3 }
        #expect(setup.changesReader.changesReads.count == 3)
    }

    @Test func itsWindowBecomingKeyRereadsTheShownProject() async throws {
        let setup = SSHProjectPanelSetup()
        try await setup.showProjectWithItsSourceFolderAndNotesOpen()
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let window = Self.window(
            showing: Color.clear.modifier(SSHProjectRereading(store: store, panels: ProjectFilesPanels(firstPanel: setup.panel))))
        defer { window.close() }
        try await Self.settle(window)

        NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: window)
        try await ProjectFilesWaiting.until { setup.changesReader.changesReads.count == 2 }

        #expect(setup.changesReader.changesReads.count == 2)
    }

    private static func window(showing view: some View) -> NSWindow {
        _ = NSApplication.shared
        let window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 200, height: 200), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: view)
        return window
    }

    private static func settle(_ window: NSWindow) async throws {
        for _ in 0..<4 {
            window.contentView?.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(25))
        }
    }
}
