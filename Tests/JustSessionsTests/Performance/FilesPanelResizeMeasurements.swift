import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized, .oneSyntheticMouseDragAtATime)
struct FilesPanelResizeMeasurements {
    private static let moveCount = 120

    @Test func draggingTheDividersBesideTheFileList() async throws {
        let names = (0..<300).map { "File \($0).swift" }
        try await measure("file list, 300 files", fileNames: names, opening: nil)
    }

    @Test(arguments: [20, 100, 400])
    func draggingTheDividersBesideMarkdown(sectionCount: Int) async throws {
        let markdown = (0..<sectionCount).map(Self.markdownSection).joined(separator: "\n")
        try await measure("Markdown, \(sectionCount) sections, \(markdown.utf8.count) bytes", opening: ("notes.md", markdown))
    }

    @Test(arguments: [0, 0.75])
    func draggingTheDividersBesideCode(scrolledThrough fraction: CGFloat) async throws {
        let code = (0..<4_000).map { "    let value\($0) = compute(\($0), named: \"a fairly long argument that wraps in a narrow panel\")" }
            .joined(separator: "\n")
        try await measure(
            "Swift, 4,000 lines, \(code.utf8.count) bytes, scrolled through \(Int(fraction * 100))%", opening: ("Values.swift", code),
            scrolledThrough: fraction)
    }

    private static func markdownSection(_ index: Int) -> String {
        """
        ## Section \(index)

        The panel sits below the tab bar, which runs above the terminal and the panel, and always leaves room for the button. A drag is measured in window coordinates so the panes **never** shake, and `widths` round to whole points.

        - Folders come first, then files, each in Finder's order.
        - A folder is listed each time it is expanded, one level at a time.

        ```swift
        let width = min(max(proposedWidth.rounded(), minimumWidth), maximumWidth)
        ```

        """
    }

    private func measure(
        _ scenario: String, fileNames: [String] = [], opening file: (name: String, text: String)?, scrolledThrough fraction: CGFloat = 0
    ) async throws {
        guard SidebarInteractionMeasurements.isEnabled else { return }
        let fixture = try FilesPanelResizeFixture(fileNames: fileNames)
        defer { fixture.close() }
        try await fixture.show()
        if let file { try await fixture.open(file.text, named: file.name) }
        if fraction > 0 { try await fixture.scrollTheFile(through: fraction) }
        if let file { perfReport(scenario, "reopening the tab", try await fixture.timedReopen(file.name)) }
        if fraction > 0 { try await fixture.scrollTheFile(through: fraction) }
        for divider in FilesPanelResizeFixture.Divider.allCases {
            let durations = try await fixture.timedDrag(of: divider, moveCount: Self.moveCount).sorted()
            let metric = "\(divider.rawValue) divider, a move"
            perfReport(scenario, "\(metric), median", durations[durations.count / 2])
            perfReport(scenario, "\(metric), p90", durations[durations.count * 9 / 10])
        }
    }
}

@MainActor
private final class FilesPanelResizeFixture {
    enum Divider: String, CaseIterable {
        case sidebar = "sidebar's"
        case filesPanel = "Files panel's"
    }

    private static let size = CGSize(width: 1_600, height: 900)
    private static let sidebarWidth: CGFloat = 248
    private static let panelWidth: CGFloat = 500

    private let settings: IsolatedUserDefaults
    private let folder: ProjectFilesFixture
    private let store: ConversationStore
    private let model: ProjectFilesPanelModel
    private let window: NSWindow
    private var hostingView: NSHostingView<AnyView>?
    private var eventTimestamp = ProcessInfo.processInfo.systemUptime

    init(fileNames: [String]) throws {
        _ = NSApplication.shared
        settings = try IsolatedUserDefaults()
        settings.userDefaults.set(Double(Self.sidebarWidth), forKey: "conversationSidebarWidth")
        settings.userDefaults.set(Double(Self.panelWidth), forKey: "filesPanelWidth")
        folder = try ProjectFilesFixture()
        for name in fileNames { try folder.write("", to: name) }
        store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        model = ProjectFilesPanelModel(
            browser: ProjectFileBrowser(folderWatching: .off),
            makePreview: { ProjectFilePreviewModel(folderWatching: .off) }, changes: ProjectChangesModel(folderWatching: .off))
        window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: -8_000, y: -8_000), size: Self.size), styleMask: [.borderless],
            backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
    }

    func show() async throws {
        model.follow(ProjectLocation(host: .thisMac, path: folder.path), hostIsDisconnected: false)
        model.setShown(true)
        let view = ResizableSidebarLayout(isSidebarHidden: false) {
            Color.gray
        } detail: {
            ResizableFilesPanelLayout(isPanelShown: true) {
                Color.red
            } panel: {
                FilesPanel(
                    store: store, model: model, searchText: .constant(""),
                    isExpanded: .constant(false))
            }
        }
        .defaultAppStorage(settings.userDefaults)
        let hostingView = NSHostingView(rootView: Self.takingPressesThatActivateTheWindow(view))
        self.hostingView = hostingView
        window.contentView = hostingView
        window.orderFrontRegardless()
        try await ProjectFilesWaiting.until { model.browser.tree?.hasListedRoot == true }
        try await settle()
    }

    func open(_ text: String, named name: String) async throws {
        let fileURL = try folder.write(text, to: name)
        model.openFile(ProjectFileReference(host: .thisMac, path: fileURL.path, projectPath: folder.path), keepsOpen: true)
        try await ProjectFilesWaiting.until { model.fileGroupPreview.content != nil }
        try await settle()
    }

    func scrollTheFile(through fraction: CGFloat) async throws {
        try await Task.sleep(for: .seconds(2))
        let scrollView = try #require(hostingView.flatMap(Self.textScrollView(in:)))
        let textHeight = try #require(scrollView.documentView).frame.height
        scrollView.contentView.scroll(to: NSPoint(x: scrollView.contentView.bounds.minX, y: textHeight * fraction))
        scrollView.reflectScrolledClipView(scrollView.contentView)
        try await settle()
    }

    private static func textScrollView(in view: NSView) -> NSScrollView? {
        if let scrollView = view as? NSScrollView, scrollView.documentView is NSTextView { return scrollView }
        return view.subviews.lazy.compactMap(textScrollView(in:)).first
    }

    func timedReopen(_ name: String) async throws -> Duration {
        var durations: [Duration] = []
        let file = ProjectFileReference(
            host: .thisMac, path: folder.folder.appendingPathComponent(name).path, projectPath: folder.path)
        for _ in 0..<5 {
            model.selectTab(.files)
            try await settle()
            durations.append(
                ContinuousClock().measure {
                    model.selectTab(.file(file))
                    hostingView?.layoutSubtreeIfNeeded()
                    window.displayIfNeeded()
                })
            try await settle()
        }
        return durations.sorted()[2]
    }

    func timedDrag(of divider: Divider, moveCount: Int) async throws -> [Duration] {
        let startX = divider == .sidebar ? Self.sidebarWidth + 4 : Self.size.width - Self.panelWidth + 4
        NSApp.sendEvent(try event(.leftMouseDown, atX: startX))
        try await Task.sleep(for: .milliseconds(20))
        var durations: [Duration] = []
        for move in 1...moveCount {
            let distance = CGFloat(min(move, moveCount - move)) * 3
            let event = try event(.leftMouseDragged, atX: startX + (divider == .sidebar ? distance : -distance))
            durations.append(
                ContinuousClock().measure {
                    NSApp.sendEvent(event)
                    hostingView?.layoutSubtreeIfNeeded()
                    window.displayIfNeeded()
                })
            try await Task.sleep(for: .milliseconds(2))
        }
        NSApp.sendEvent(try event(.leftMouseUp, atX: startX))
        try await settle()
        return durations
    }

    func close() {
        hostingView?.rootView = AnyView(EmptyView())
        window.close()
        settings.removeSuite()
        folder.remove()
    }

    private func event(_ type: NSEvent.EventType, atX x: CGFloat) throws -> NSEvent {
        eventTimestamp += 0.02
        return try #require(
            NSEvent.mouseEvent(
                with: type, location: CGPoint(x: x, y: Self.size.height / 2), modifierFlags: [], timestamp: eventTimestamp,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1,
                pressure: type == .leftMouseUp ? 0 : 1))
    }

    private static func takingPressesThatActivateTheWindow(_ content: some View) -> AnyView {
        if #available(macOS 15, *) { return AnyView(content.allowsWindowActivationEvents(true)) }
        return AnyView(content)
    }

    private func settle() async throws {
        for _ in 0..<6 {
            hostingView?.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(30))
        }
    }
}
