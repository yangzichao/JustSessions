import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
final class FilesPanelWindowFixture {
    static let size = CGSize(width: 1_000, height: 600)

    private let settings: IsolatedUserDefaults
    private let store: ConversationStore
    private let model: ProjectFilesPanelModel
    private let window: NSWindow
    private var hostingView: NSHostingView<AnyView>?
    private var eventTimestamp = ProcessInfo.processInfo.systemUptime

    init() throws {
        _ = NSApplication.shared
        settings = try IsolatedUserDefaults()
        store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let project = ProjectLocation(host: .thisMac, path: "/p")
        model = ProjectFilesPanelModel(
            browser: ProjectFileBrowser(lister: FakeProjectFolders([project.path: []]).lister, folderWatching: .off),
            makePreview: { ProjectFilePreviewModel(folderWatching: .off) }, changes: ProjectChangesModel(folderWatching: .off))
        model.follow(project, hostIsDisconnected: false)
        // Borderless, so it can sit far off screen; on screen, so SwiftUI takes the mouse events sent to it.
        window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: -8_000, y: -8_000), size: Self.size), styleMask: [.borderless],
            backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
    }

    var savedPosition: FilesPanelPosition? {
        settings.userDefaults.string(forKey: FilesPanelPosition.userDefaultsKey).flatMap(FilesPanelPosition.init(rawValue:))
    }

    func show() async throws {
        let hostingView = NSHostingView(
            rootView: AnyView(
                ResizableFilesPanelLayout(isPanelShown: true) {
                    Color.red
                } panel: {
                    FilesPanel(
                        store: store, model: model, tabArrangement: .constant(.standard), searchText: .constant(""),
                        isExpanded: .constant(false))
                }
                .defaultAppStorage(settings.userDefaults)))
        self.hostingView = hostingView
        window.contentView = hostingView
        window.orderFrontRegardless()
        try await settle()
    }

    func drag(from start: CGPoint, to end: CGPoint) async throws {
        try await send(.leftMouseDown, at: start)
        let stepCount = 10
        for step in 1...stepCount {
            let fraction = CGFloat(step) / CGFloat(stepCount)
            try await send(
                .leftMouseDragged, at: CGPoint(x: start.x + (end.x - start.x) * fraction, y: start.y + (end.y - start.y) * fraction))
        }
        try await send(.leftMouseUp, at: end)
        try await settle()
    }

    func click(at point: CGPoint) async throws {
        try await send(.leftMouseDown, at: point)
        try await send(.leftMouseUp, at: point)
        try await settle()
    }

    func close() {
        hostingView?.rootView = AnyView(EmptyView())
        window.close()
        settings.removeSuite()
    }

    private func send(_ type: NSEvent.EventType, at pointFromTop: CGPoint) async throws {
        eventTimestamp += 0.02
        let event = try #require(
            NSEvent.mouseEvent(
                with: type, location: CGPoint(x: pointFromTop.x, y: Self.size.height - pointFromTop.y), modifierFlags: [],
                timestamp: eventTimestamp, windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1,
                pressure: type == .leftMouseUp ? 0 : 1))
        NSApp.sendEvent(event)
        try await Task.sleep(for: .milliseconds(20))
    }

    private func settle() async throws {
        for _ in 0..<6 {
            hostingView?.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(30))
        }
    }
}
