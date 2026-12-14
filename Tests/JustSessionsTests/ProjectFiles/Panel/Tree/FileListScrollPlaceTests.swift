import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct FileListScrollPlaceTests {
    private static let project = ProjectLocation(host: .ssh("devbox"), path: "/srv/api")
    private static let fileNames = (0..<400).map { String(format: "file-%03d.txt", $0) }

    @Test func aReturningListShowsThePlaceItWasLeftAt() async throws {
        let fixture = try await Fixture()
        defer { fixture.close() }
        try await fixture.show(shownFileName: "file-010.txt")
        fixture.scroll(toY: 5_000)
        try await fixture.settle()
        let offset = try fixture.offset
        #expect(abs(offset - 5_000) < 1)

        try await fixture.show(shownFileName: "file-010.txt")

        #expect(abs(try fixture.offset - offset) < 1)
    }

    @Test func aListThatReturnsWithAnotherFileShownScrollsToItsRow() async throws {
        let fixture = try await Fixture()
        defer { fixture.close() }
        try await fixture.show(shownFileName: "file-010.txt")
        fixture.scroll(toY: 5_000)
        try await fixture.settle()

        try await fixture.show(shownFileName: "file-011.txt")

        #expect(try fixture.offset < 1_000)
    }

    @MainActor
    private final class Fixture {
        private let settings: IsolatedUserDefaults
        private let store: ConversationStore
        private let browser: ProjectFileBrowser
        private let scrollPlaces = FilesPanelScrollPlaces()
        private let window: NSWindow
        private var hostingView = NSHostingView(rootView: AnyView(EmptyView()))

        init() async throws {
            _ = NSApplication.shared
            settings = try IsolatedUserDefaults()
            store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
            let entries = fileNames.map { ProjectFileEntry(name: $0, inFolder: project.path, isFolder: false) }
            browser = ProjectFileBrowser(lister: FakeProjectFolders([project.path: entries]).lister, folderWatching: .off)
            window = NSWindow(
                contentRect: CGRect(x: -8_000, y: -8_000, width: 320, height: 500), styleMask: [.borderless], backing: .buffered,
                defer: false)
            window.isReleasedWhenClosed = false
            browser.setShown(true)
            browser.show(project, hostIsDisconnected: false)
            try await ProjectFilesWaiting.until { [browser] in browser.tree?.hasListedRoot == true }
        }

        func show(shownFileName: String) async throws {
            let shownFile = ProjectFileReference(
                host: project.host, path: project.path + "/" + shownFileName, projectPath: project.path)
            hostingView = NSHostingView(
                rootView: AnyView(
                    ProjectFileTreeRows(
                        store: store, browser: browser, tree: try #require(browser.tree), project: project, shownFile: shownFile,
                        scrollPlaces: scrollPlaces, onShowFile: { _ in }, onKeepFileOpen: { _ in }
                    )
                    .defaultAppStorage(settings.userDefaults)))
            window.contentView = hostingView
            window.orderFrontRegardless()
            try await settle()
        }

        func settle() async throws {
            for _ in 0..<6 {
                hostingView.layoutSubtreeIfNeeded()
                try await Task.sleep(for: .milliseconds(30))
            }
        }

        var offset: CGFloat {
            get throws { try #require(scrollView).contentView.bounds.minY }
        }

        func scroll(toY y: CGFloat) {
            guard let scrollView else { return }
            scrollView.contentView.scroll(to: NSPoint(x: 0, y: y))
            scrollView.reflectScrolledClipView(scrollView.contentView)
        }

        func close() {
            hostingView.rootView = AnyView(EmptyView())
            window.close()
            settings.removeSuite()
        }

        private var scrollView: NSScrollView? { Self.scrollView(in: hostingView) }

        private static func scrollView(in view: NSView) -> NSScrollView? {
            (view as? NSScrollView) ?? view.subviews.lazy.compactMap(scrollView(in:)).first
        }
    }
}
