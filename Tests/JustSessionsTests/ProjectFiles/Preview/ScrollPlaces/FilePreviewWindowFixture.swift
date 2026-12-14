import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
final class FilePreviewWindowFixture {
    let scrollPlaces = FilesPanelScrollPlaces()
    let file = ProjectFileReference(host: .ssh("devbox"), path: "/srv/notes.md", projectPath: "/srv")
    private let settings: IsolatedUserDefaults
    private let store: ConversationStore
    private let content: LockedValue<ProjectFilePreviewContent>
    private let preview: ProjectFilePreviewModel
    private let window: NSWindow
    private(set) var hostingView = NSHostingView(rootView: AnyView(EmptyView()))

    init(_ shownContent: ProjectFilePreviewContent, size: CGSize = CGSize(width: 480, height: 700)) async throws {
        _ = NSApplication.shared
        settings = try IsolatedUserDefaults()
        store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let content = LockedValue(shownContent)
        self.content = content
        preview = ProjectFilePreviewModel(loader: ProjectFilePreviewLoader { _ in content.value }, folderWatching: .off)
        window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: -8_000, y: -8_000), size: size), styleMask: [.borderless], backing: .buffered,
            defer: false)
        window.isReleasedWhenClosed = false
        preview.show(file)
        try await ProjectFilesWaiting.until { preview.content != nil }
    }

    func show() {
        let pane = ProjectFilePreviewPane(store: store, preview: preview, scrollPlaces: scrollPlaces) { EmptyView() }
        hostingView = NSHostingView(rootView: AnyView(pane.defaultAppStorage(settings.userDefaults)))
        window.contentView = hostingView
        window.orderFrontRegardless()
        hostingView.layoutSubtreeIfNeeded()
    }

    func hide() {
        hostingView.rootView = AnyView(EmptyView())
        hostingView.layoutSubtreeIfNeeded()
    }

    func change(to newContent: ProjectFilePreviewContent) async throws {
        content.update { $0 = newContent }
        preview.reload()
        try await ProjectFilesWaiting.until { preview.content == newContent }
        try await settle()
    }

    func resize(toWidth width: CGFloat) {
        window.setContentSize(CGSize(width: width, height: window.frame.height))
        hostingView.layoutSubtreeIfNeeded()
    }

    func settle() async throws {
        for _ in 0..<6 {
            hostingView.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(30))
        }
    }

    func scrollView() throws -> NSScrollView {
        try #require(Self.scrollViews(in: hostingView).max { $0.frame.height < $1.frame.height })
    }

    func textViews() throws -> [NSTextView] {
        Self.textViews(in: try scrollView().contentView)
    }

    func scroll(toY y: CGFloat) throws {
        let scrollView = try scrollView()
        let clipView = scrollView.contentView
        var bounds = clipView.bounds
        bounds.origin.y = y
        clipView.scroll(to: clipView.constrainBoundsRect(bounds).origin)
        scrollView.reflectScrolledClipView(clipView)
    }

    func scrollToEnd() async throws {
        for _ in 0..<4 {
            try scroll(toY: try #require(try scrollView().documentView).frame.height)
            try await settle()
        }
    }

    func close() {
        hostingView.rootView = AnyView(EmptyView())
        window.close()
        preview.clear()
        settings.removeSuite()
    }

    private static func textViews(in view: NSView) -> [NSTextView] {
        ((view as? NSTextView).map { [$0] } ?? []) + view.subviews.flatMap(textViews(in:))
    }

    private static func scrollViews(in view: NSView) -> [NSScrollView] {
        (view as? NSScrollView).map { [$0] } ?? view.subviews.flatMap(scrollViews(in:))
    }
}
