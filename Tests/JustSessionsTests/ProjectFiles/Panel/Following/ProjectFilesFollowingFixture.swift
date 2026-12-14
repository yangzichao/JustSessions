import AppKit
import Observation
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
@Observable
final class ProjectFilesFollowingInputs {
    var isPanelShown = true
    var previewedConversation: Conversation?
}

@MainActor
final class ProjectFilesFollowingFixture {
    let store: ConversationStore
    let folders: FakeProjectFolders
    let panels: ProjectFilesPanels
    let inputs = ProjectFilesFollowingInputs()
    private let settings: IsolatedUserDefaults
    private let hostingView = NSHostingView(rootView: AnyView(EmptyView()))
    private let window: NSWindow

    init(folders: FakeProjectFolders) throws {
        _ = NSApplication.shared
        settings = try IsolatedUserDefaults()
        store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        self.folders = folders
        panels = ProjectFilesPanels(
            firstPanel: ProjectFilesPanelModel(
                browser: ProjectFileBrowser(lister: folders.lister, folderWatching: .off),
                makePreview: { ProjectFilePreviewModel(folderWatching: .off) }))
        window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 360, height: 400), styleMask: [.borderless], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
    }

    var panel: ProjectFilesPanelModel { panels.shown }

    func showPanelFollowing() async throws {
        hostingView.rootView = AnyView(
            ProjectFilesFollowingHarness(store: store, panels: panels, inputs: inputs)
                .defaultAppStorage(settings.userDefaults)
        )
        try await settle()
    }

    @discardableResult
    func openTab(in projectPath: String, on host: SessionHost = .thisMac) -> TerminalSession {
        let tab = makeTab(in: projectPath, on: host)
        store.openTerminal(tab)
        return tab
    }

    func makeTab(in projectPath: String, on host: SessionHost = .thisMac) -> TerminalSession {
        TerminalSession(
            engine: .swiftTerm,
            conversation: nil, provider: nil, projectPath: projectPath, action: nil, displayTitle: "Tab",
            command: NativeCLICommand(executablePath: "/usr/bin/true", arguments: [], workingDirectory: projectPath, environment: []),
            host: host
        )
    }

    func settle() async throws {
        for _ in 0..<4 {
            hostingView.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(25))
        }
    }

    func waitUntil(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let deadline = ContinuousClock.now + .seconds(60)
        while !condition(), ContinuousClock.now < deadline {
            hostingView.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(condition(), sourceLocation: sourceLocation)
    }

    func close() {
        store.closeAllTerminals()
        hostingView.rootView = AnyView(EmptyView())
        window.close()
        settings.removeSuite()
    }
}

private struct ProjectFilesFollowingHarness: View {
    let store: ConversationStore
    let panels: ProjectFilesPanels
    @Bindable var inputs: ProjectFilesFollowingInputs

    var body: some View {
        Color.clear
            .modifier(
                ProjectFilesFollowing(
                    store: store, panels: panels, isPanelShown: inputs.isPanelShown, previewedConversation: inputs.previewedConversation)
            )
            .modifier(FilesPanelPreviewRequests(store: store, panels: panels, isPanelShown: $inputs.isPanelShown))
    }
}
