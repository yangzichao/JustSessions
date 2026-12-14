import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct TerminalTabLinkOpeningTests {
    @Test func byDefaultAFilePreviewsInTheTabsFilesPanel() throws {
        let scenario = try Scenario(files: ["plan.md", "Sources/main.swift"])
        defer { scenario.tearDown() }

        scenario.click("plan.md:12")
        let request = try #require(scenario.fixture.store.filesPanelPreviewRequest)
        scenario.click("Sources/")
        scenario.click("https://example.com/docs")

        #expect(
            request.file == ProjectFileReference(host: .thisMac, path: scenario.url("plan.md").path, projectPath: scenario.folder.path))
        #expect(request.project == ProjectLocation(host: .thisMac, path: scenario.folder.path))
        #expect(scenario.openedURLs.map(\.path) == [scenario.url("Sources").path, "/docs"])
        #expect(scenario.editorOpenings.isEmpty)
    }

    @Test func aTabInASymlinkedProjectFolderAsksForItsFilesPanelsOwnProject() throws {
        let scenario = try Scenario(files: ["plan.md"], opensProjectThroughASymlink: true)
        defer { scenario.tearDown() }

        scenario.click("plan.md")

        let request = try #require(scenario.fixture.store.filesPanelPreviewRequest)
        #expect(request.project == ProjectLocation(key: scenario.tab.projectDirectoryKey))
        #expect(request.project.path != scenario.tab.projectPath)
        #expect(request.filesPanelID == scenario.tab.filesPanelID)
    }

    @Test func clickingTheSameFileAgainAsksAgain() throws {
        let scenario = try Scenario(files: ["plan.md"])
        defer { scenario.tearDown() }

        scenario.click("plan.md")
        let firstRequest = try #require(scenario.fixture.store.filesPanelPreviewRequest)
        scenario.click("plan.md")

        #expect(scenario.fixture.store.filesPanelPreviewRequest?.file == firstRequest.file)
        #expect(scenario.fixture.store.filesPanelPreviewRequest != firstRequest)
    }

    @Test func aPackageOpensInItsDefaultAppInsteadOfThePanel() throws {
        let scenario = try Scenario(files: ["Notes.rtfd/TXT.rtf"])
        defer { scenario.tearDown() }

        scenario.click("Notes.rtfd")

        #expect(scenario.openedURLs.map(\.path) == [scenario.url("Notes.rtfd").path])
        #expect(scenario.fixture.store.filesPanelPreviewRequest == nil)
    }

    @Test func aLinkToAFilePreviewsInTheFilesPanelLikeTheFile() throws {
        let scenario = try Scenario(files: ["AGENTS.md"])
        defer { scenario.tearDown() }
        try FileManager.default.createSymbolicLink(at: scenario.url("CLAUDE.md"), withDestinationURL: scenario.url("AGENTS.md"))

        scenario.click("CLAUDE.md")

        #expect(scenario.fixture.store.filesPanelPreviewRequest?.file.path == scenario.url("CLAUDE.md").path)
        #expect(scenario.openedURLs.isEmpty)
        #expect(scenario.menuItems(for: "CLAUDE.md").map(\.title).contains("Preview in Files Panel"))
    }

    @Test func openingInTheDefaultAppLeavesOutTheLine() throws {
        let scenario = try Scenario(files: ["plan.md"], choice: .defaultApp)
        defer { scenario.tearDown() }

        scenario.click("plan.md:12")

        #expect(scenario.openedURLs == [scenario.url("plan.md")])
        #expect(scenario.fixture.store.filesPanelPreviewRequest == nil)
    }

    @Test func aTabOnAnSSHHostPreviewsPathsInTheFilesPanelWhateverTheChoice() throws {
        let scenario = try Scenario(files: [], host: .ssh("devbox"), choice: .editor(name: "Zed"))
        defer { scenario.tearDown() }
        var previewedPaths: [String] = []

        for link in ["plan.md:12", "/etc/hosts", "~/notes/today.md", "file:///srv/app/log.txt"] {
            scenario.click(link)
            let request = try #require(scenario.fixture.store.filesPanelPreviewRequest)
            #expect(request.file.host == .ssh("devbox"))
            #expect(request.file.projectPath == scenario.folder.path)
            #expect(request.project == ProjectLocation(host: .ssh("devbox"), path: scenario.folder.path))
            previewedPaths.append(request.file.path)
        }
        scenario.click("https://example.com/docs")

        #expect(previewedPaths == [scenario.folder.path + "/plan.md", "/etc/hosts", "~/notes/today.md", "/srv/app/log.txt"])
        #expect(scenario.openedURLs == [URL(string: "https://example.com/docs")!])
        #expect(scenario.editorOpenings.isEmpty)
        #expect(scenario.shownMenus.isEmpty)
    }

    @Test func aPathOnAnSSHHostOffersAPreviewAndItsPath() throws {
        let scenario = try Scenario(files: [], host: .ssh("devbox"))
        defer { scenario.tearDown() }

        let titles = scenario.menuItems(for: "src/app.py").map(\.title)

        #expect(titles == ["Preview in Files Panel", "Copy Path"])
    }

    @Test func withAnEditorChosenATextFileOpensInItAtItsLine() async throws {
        let scenario = try Scenario(files: ["Sources/main.swift"], choice: .editor(name: "Zed"))
        defer { scenario.tearDown() }

        scenario.click("Sources/main.swift:42:7")

        try await expectEventually { !scenario.editorOpenings.isEmpty }
        #expect(scenario.editorOpenings.map(\.editorName) == ["Zed"])
        #expect(
            scenario.editorOpenings.map(\.item) == [
                TerminalLinkLocalItem(
                    url: scenario.url("Sources/main.swift"), kind: .file, lineNumber: 42, columnNumber: 7
                )
            ])
        #expect(scenario.openedURLs.isEmpty)
    }

    @Test func withAnEditorChosenAnImageStillOpensInItsDefaultAppAndAFolderInTheFinder() throws {
        let scenario = try Scenario(files: ["screenshot.png", "Sources/main.swift"], choice: .editor(name: "Zed"))
        defer { scenario.tearDown() }

        scenario.click("screenshot.png")
        scenario.click("Sources/")
        scenario.click("https://example.com/docs")

        #expect(
            scenario.openedURLs.map(\.path) == [
                scenario.url("screenshot.png").path, scenario.url("Sources").path, "/docs",
            ])
        #expect(scenario.editorOpenings.isEmpty)
    }

    @Test func aChosenEditorThatIsNoLongerInstalledLeavesTheFileToItsDefaultApp() throws {
        let scenario = try Scenario(files: ["plan.md"], choice: .editor(name: "Sublime Text"))
        defer { scenario.tearDown() }

        scenario.click("plan.md")

        #expect(scenario.openedURLs == [scenario.url("plan.md")])
        #expect(scenario.editorOpenings.isEmpty)
    }

    @Test func aChosenEditorThatFailsToOpenTheFileSaysSo() async throws {
        let scenario = try Scenario(files: ["plan.md"], choice: .editor(name: "Zed"))
        defer { scenario.tearDown() }
        scenario.tab.linkOpener.openInEditor = { _, _ in throw ExternalEditorCommandLineToolError.failed("No window to open it in") }

        scenario.click("plan.md")

        try await expectEventually { scenario.fixture.store.alert != nil }
        #expect(scenario.fixture.store.alert?.message == "Could not open plan.md in Zed: No window to open it in")
    }

    @Test func askingEachTimeShowsTheLinksItemsOverTheTerminal() throws {
        let scenario = try Scenario(files: ["plan.md", "screenshot.png"], choice: .askEachTime)
        defer { scenario.tearDown() }

        scenario.click("plan.md:12")
        scenario.click("screenshot.png")

        #expect(
            scenario.shownMenus.map { TerminalContextMenuFixture.titles(of: $0.menu) } == [
                ["Open", "Open in", "Preview in Files Panel", "Reveal in Finder", "Copy Path"],
                ["Open", "Open in", "Preview in Files Panel", "Reveal in Finder", "Copy Path"],
            ])
        #expect(scenario.shownMenus.allSatisfy { $0.view === scenario.tab.terminalView })
        #expect(scenario.openedURLs.isEmpty)

        try TerminalContextMenuFixture.choose(TerminalContextMenuFixture.item("Open", in: scenario.shownMenus[0].menu))
        #expect(scenario.openedURLs == [scenario.url("plan.md")])
        try TerminalContextMenuFixture.choose(
            TerminalContextMenuFixture.item("Preview in Files Panel", in: scenario.shownMenus[1].menu))
        #expect(scenario.fixture.store.filesPanelPreviewRequest?.file.path == scenario.url("screenshot.png").path)
    }

    @Test func askingEachTimeLeavesWebPagesAndFoldersAsTheyWere() throws {
        let scenario = try Scenario(files: ["Sources/main.swift"], choice: .askEachTime)
        defer { scenario.tearDown() }

        scenario.click("https://example.com/docs")
        scenario.click("Sources/")

        #expect(scenario.openedURLs.map(\.path) == ["/docs", scenario.url("Sources").path])
        #expect(scenario.shownMenus.isEmpty)
    }

    @Test func aTabShownInItsWindowHandsItsClickedLinksOver() throws {
        let fixture = try TerminalContextMenuFixture()
        defer { fixture.tearDown() }
        let tab = fixture.openTab(engine: .swiftTerm)
        var clickedLinks: [String] = []
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 400), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = NSHostingView(
            rootView: TerminalWorkspaceView(
                session: tab, isShown: true, isActive: false, onReconnect: nil, onCheckHost: nil, onFocus: {},
                makeContextMenu: { _ in NSMenu() },
                onOpenLink: { clickedLinks.append($0) }
            ))
        window.contentView?.layoutSubtreeIfNeeded()

        tab.terminalView.onOpenLink?("plan.md:12")
        window.contentView = nil

        #expect(clickedLinks == ["plan.md:12"])
    }
}

@MainActor
private final class Scenario {
    let fixture: TerminalContextMenuFixture
    let tab: TerminalSession
    let folder: URL
    private(set) var openedURLs: [URL] = []
    private(set) var editorOpenings: [(item: TerminalLinkLocalItem, editorName: String)] = []
    private(set) var shownMenus: [(menu: NSMenu, view: NSView)] = []
    private let isolatedUserDefaults: IsolatedUserDefaults
    private let settingsStore: FileLinkClickSettingsStore

    init(
        files: [String], host: SessionHost = .thisMac, choice: FileLinkClickChoice? = nil, opensProjectThroughASymlink: Bool = false
    ) throws {
        folder = try makeTemporaryDirectory()
        for file in files {
            let url = folder.appendingPathComponent(file)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: url)
        }
        fixture = try TerminalContextMenuFixture()
        var projectPath = folder.path
        if opensProjectThroughASymlink {
            let link = folder.appendingPathComponent("link-to-project")
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: folder)
            projectPath = link.path
        }
        tab = fixture.openTab(engine: .swiftTerm, projectPath: projectPath, host: host)
        isolatedUserDefaults = try IsolatedUserDefaults()
        settingsStore = FileLinkClickSettingsStore(userDefaults: isolatedUserDefaults.userDefaults)
        if let choice { settingsStore.setChoice(choice) }
        tab.linkOpener.openURL = { [weak self] in self?.openedURLs.append($0) }
        tab.linkOpener.openInEditor = { [weak self] item, editor in self?.editorOpenings.append((item, editor.name)) }
    }

    func url(_ relativePath: String) -> URL {
        folder.appendingPathComponent(relativePath)
    }

    func click(_ link: String) {
        actions.openClicked(link)
    }

    func menuItems(for link: String) -> [NSMenuItem] {
        actions.menuItems(for: link)
    }

    private var actions: TerminalLinkActions {
        TerminalLinkActions(
            store: fixture.store,
            tab: tab,
            editorStore: Self.editorStore,
            fileLinkClickSettingsStore: settingsStore,
            popUpMenu: { [weak self] menu, view in self?.shownMenus.append((menu, view)) }
        )
    }

    func tearDown() {
        fixture.tearDown()
        isolatedUserDefaults.removeSuite()
        try? FileManager.default.removeItem(at: folder)
    }

    private static var editorStore: ExternalEditorStore {
        let installedApplications = [
            "dev.zed.Zed": URL(fileURLWithPath: "/Applications/Zed.app"),
            "com.microsoft.VSCode": URL(fileURLWithPath: "/Applications/Visual Studio Code.app"),
        ]
        return ExternalEditorStore(
            applicationURLForBundleIdentifier: { installedApplications[$0] },
            vsCodeFamilyCommandLineToolForApplication: { _ in nil }
        )
    }
}
