import AppKit
import Testing

@testable import JustSessions

@MainActor
struct WindowsKeptOnTopTests {
    private let isolatedUserDefaults: IsolatedUserDefaults
    private let windowsKeptOnTop: WindowsKeptOnTop

    init() throws {
        isolatedUserDefaults = try IsolatedUserDefaults()
        windowsKeptOnTop = WindowsKeptOnTop(userDefaults: isolatedUserDefaults.userDefaults)
    }

    @Test func theMenuFollowsTheFrontWindow() {
        defer { isolatedUserDefaults.removeSuite() }
        #expect(windowsKeptOnTop.isFrontWindowKeptOnTop == nil)
        let first = openInFront(.workspace)
        windowsKeptOnTop.setFrontWindowKeptOnTop(true)
        let second = makeWindow()
        bringToFront(second)
        #expect(windowsKeptOnTop.isFrontWindowKeptOnTop == true)
        windowsKeptOnTop.setFrontWindowKeptOnTop(false)
        #expect(first.level == .normal)
        #expect(windowsKeptOnTop.isFrontWindowKeptOnTop == false)
        first.close()
        #expect(windowsKeptOnTop.isFrontWindowKeptOnTop == nil)
    }

    @Test func aWindowKeptOnTopShowsOnEveryDesktopAndStaysInMissionControlTheWindowCycleAndFullScreen() {
        defer { isolatedUserDefaults.removeSuite() }
        let window = openInFront(.workspace)
        windowsKeptOnTop.setFrontWindowKeptOnTop(true)
        #expect(window.level == .floating)
        #expect(window.collectionBehavior.isSuperset(of: [.managed, .participatesInCycle, .fullScreenPrimary, .canJoinAllSpaces]))
        windowsKeptOnTop.setFrontWindowKeptOnTop(false)
        #expect(window.level == .normal)
        #expect(!window.collectionBehavior.contains(.canJoinAllSpaces))
    }

    @Test func aWindowInFullScreenIsAtTheNormalLevelSoItCanLeave() {
        defer { isolatedUserDefaults.removeSuite() }
        let window = openInFront(.workspace)
        windowsKeptOnTop.setFrontWindowKeptOnTop(true)
        NotificationCenter.default.post(name: NSWindow.didEnterFullScreenNotification, object: window)
        #expect(window.level == .normal)
        #expect(windowsKeptOnTop.isFrontWindowKeptOnTop == true)
        NotificationCenter.default.post(name: NSWindow.didExitFullScreenNotification, object: window)
        #expect(window.level == .floating)
    }

    @Test func aWindowOpenedFromOneKeptOnTopIsKeptOnTopToo() {
        defer { isolatedUserDefaults.removeSuite() }
        let main = openInFront(.workspace)
        #expect(open(.workspace).level == .normal)
        windowsKeptOnTop.setFrontWindowKeptOnTop(true)
        #expect(open(.workspace).level == .floating)
        let reading = open(.reading)
        #expect(reading.level == .floating)

        bringToFront(reading)
        windowsKeptOnTop.setFrontWindowKeptOnTop(false)
        #expect(reading.level == .normal)
        bringToFront(main)
        windowsKeptOnTop.broughtForwardFromFrontWindow(reading)
        #expect(reading.level == .floating)
    }

    @Test func theNextLaunchKeepsItsWindowOnTopWhenTheOldestWindowWas() {
        defer { isolatedUserDefaults.removeSuite() }
        let main = openInFront(.workspace)
        let draggedOut = openInFront(.workspace)
        windowsKeptOnTop.setFrontWindowKeptOnTop(true)
        #expect(draggedOut.level == .floating)
        #expect(firstWindowOfTheNextLaunch().level == .normal)

        main.close()
        #expect(firstWindowOfTheNextLaunch().level == .floating)
        draggedOut.close()
        #expect(firstWindowOfTheNextLaunch().level == .floating)
    }

    @Test func aReadingWindowDoesNotDecideForTheNextLaunch() {
        defer { isolatedUserDefaults.removeSuite() }
        openInFront(.workspace)
        openInFront(.reading)
        windowsKeptOnTop.setFrontWindowKeptOnTop(true)
        #expect(firstWindowOfTheNextLaunch().level == .normal)
    }

    @Test func otherWindowsOfTheAppShowAboveAWindowKeptOnTop() {
        defer { isolatedUserDefaults.removeSuite() }
        openInFront(.workspace)
        let filePanel = makeWindow()
        NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: filePanel)
        #expect(filePanel.level == .normal)
        windowsKeptOnTop.setFrontWindowKeptOnTop(true)
        NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: filePanel)
        #expect(filePanel.level == .floating)
    }

    @discardableResult
    private func openInFront(_ kind: WindowsKeptOnTop.Kind) -> NSWindow {
        let window = open(kind)
        bringToFront(window)
        return window
    }

    private func open(_ kind: WindowsKeptOnTop.Kind) -> NSWindow {
        let window = makeWindow()
        windowsKeptOnTop.windowOpened(window, as: kind)
        return window
    }

    private func bringToFront(_ window: NSWindow) {
        NotificationCenter.default.post(name: NSWindow.didBecomeMainNotification, object: window)
    }

    private func firstWindowOfTheNextLaunch() -> NSWindow {
        let window = makeWindow()
        WindowsKeptOnTop(userDefaults: isolatedUserDefaults.userDefaults).windowOpened(window, as: .workspace)
        return window
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        return window
    }
}
