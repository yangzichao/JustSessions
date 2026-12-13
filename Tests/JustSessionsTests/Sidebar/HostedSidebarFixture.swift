import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
final class HostedSidebarFixture {
    @MainActor @Observable
    final class Controls {
        var sessionSelection = SessionMultiSelection()
    }

    static let sessionsPerProject = 14

    let store: ConversationStore
    let controls = Controls()
    let rowFrames = SidebarRowFrames()
    let conversations: [Conversation]
    private let settings: IsolatedUserDefaults
    private let hostingView: NSHostingView<AnyView>
    private let window: NSWindow

    init(projectCount: Int = 20, listedOn host: SessionHost = .thisMac) throws {
        _ = NSApplication.shared
        settings = try IsolatedUserDefaults()
        if let destination = host.sshDestination { RemoteHostList(hosts: [destination]).save(to: settings.userDefaults) }
        store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let newest = Date.now
        conversations = (0..<projectCount).flatMap { project in
            (0..<Self.sessionsPerProject).map { session in
                Conversation.fixture(
                    projectPath: "/tmp/justsessions-tests/project-\(project)",
                    title: "Session \(session) of project \(project)",
                    updatedAt: newest.addingTimeInterval(-Double(project * Self.sessionsPerProject + session) * 60),
                    host: host
                )
            }
        }
        store.replaceConversations(on: host, with: conversations)
        hostingView = NSHostingView(
            rootView: AnyView(
                HostedSidebar(store: store, controls: controls, rowFrames: rowFrames).defaultAppStorage(settings.userDefaults)))
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 280, height: 420), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
    }

    func conversation(session: Int, ofProject project: Int) -> Conversation {
        conversations[project * Self.sessionsPerProject + session]
    }

    @discardableResult
    func openTab(running conversation: Conversation, startedIn projectPath: String? = nil) -> TerminalSession {
        let tab = TerminalSession(
            engine: .swiftTerm,
            conversation: conversation, provider: .claude, projectPath: projectPath ?? conversation.projectPath, action: .resume,
            displayTitle: conversation.suggestedTitle,
            command: NativeCLICommand(executablePath: "/bin/cat", arguments: [], workingDirectory: "/tmp", environment: []),
            host: conversation.host
        )
        store.openTerminal(tab)
        return tab
    }

    @discardableResult
    func openPlainTerminal(in projectPath: String) -> TerminalSession {
        let tab = TerminalSession(
            engine: .swiftTerm,
            conversation: nil, provider: nil, projectPath: projectPath, action: nil, displayTitle: "Terminal",
            command: NativeCLICommand(executablePath: "/bin/cat", arguments: [], workingDirectory: "/tmp", environment: [])
        )
        store.openTerminal(tab)
        return tab
    }

    func settle(until condition: () -> Bool = { true }) async throws {
        let deadline = ContinuousClock.now + conditionTimeoutForASlowFullRun
        var boundsAtRest: [[CGRect]] = []
        while ContinuousClock.now < deadline {
            hostingView.layoutSubtreeIfNeeded()
            boundsAtRest.append(scrollViews.map(\.documentVisibleRect))
            let recentBounds = boundsAtRest.suffix(20)
            if recentBounds.count == 20, recentBounds.allSatisfy({ $0 == recentBounds.last }), condition() { return }
            try await Task.sleep(for: .milliseconds(25))
        }
    }

    func isInSight(_ rowID: SidebarRowID) -> Bool {
        guard let rowFrame = rowFrames.frame(ofRow: rowID), let visibleBounds = projectListVisibleBounds else { return false }
        return visibleBounds.insetBy(dx: 0, dy: -1).contains(rowFrame)
    }

    func turnWheelOverProjectList(by pointsPerTurn: Int, turns: Int) async throws {
        let scrollView = try #require(scrollViews.first)
        let turn = try #require(
            CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: Int32(pointsPerTurn), wheel2: 0, wheel3: 0))
        for _ in 0..<turns {
            scrollView.scrollWheel(with: try #require(NSEvent(cgEvent: turn)))
            try await Task.sleep(for: .milliseconds(25))
        }
    }

    var projectListVisibleBounds: CGRect? { scrollViews.first?.documentVisibleRect }
    var openTabListVisibleBounds: CGRect? { scrollViews.last?.documentVisibleRect }

    private var scrollViews: [NSScrollView] {
        func descendants(of view: NSView) -> [NSScrollView] {
            ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap(descendants)
        }
        return descendants(of: hostingView)
    }

    func close() {
        store.closeAllTerminals()
        hostingView.rootView = AnyView(EmptyView())
        window.close()
        settings.removeSuite()
    }
}

private struct HostedSidebar: View {
    let store: ConversationStore
    @Bindable var controls: HostedSidebarFixture.Controls
    let rowFrames: SidebarRowFrames

    var body: some View {
        ConversationSidebarView(
            store: store,
            searchText: .constant(""),
            searchScope: .constant(.namesOnly),
            recencyFilter: .constant(.all),
            providerFilter: .constant(.all),
            statusFilter: .constant(.all),
            archiveFilter: .constant(.hideArchived),
            sessionSelection: $controls.sessionSelection,
            projects: store.sidebarProjectGroups,
            allSessionCount: 0,
            recentSessionCount: 0,
            runningSessionCount: 0,
            waitingSessionCount: 0,
            archivedSessionCount: 0,
            onNewSession: {},
            onSelectConversation: { _ in },
            onRenameConversation: { _ in },
            onRenameProject: { _ in },
            onRequestDeletion: { _ in },
            onCloseTerminal: { _ in },
            onCloseTabGroup: { _, _ in },
            onCloseSelectedTabs: { _ in },
            sidebarRowFrames: rowFrames
        )
    }
}
