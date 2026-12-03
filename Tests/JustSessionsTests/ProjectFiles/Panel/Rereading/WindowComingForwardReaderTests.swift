import AppKit
import Testing

@testable import JustSessions

@MainActor
struct WindowComingForwardReaderTests {
    private final class KeyWindowStandIn: NSWindow {
        override var isKeyWindow: Bool { true }
    }

    @Test func itsWindowBecomingKeyCountsAndAnotherWindowDoesNot() {
        let notificationCenter = NotificationCenter()
        let (view, window) = Self.reportingView(in: NSWindow(), notificationCenter: notificationCenter)
        var comings = 0
        view.onComeForward = { comings += 1 }

        notificationCenter.post(name: NSWindow.didBecomeKeyNotification, object: NSWindow())
        #expect(comings == 0)
        notificationCenter.post(name: NSWindow.didBecomeKeyNotification, object: window)
        #expect(comings == 1)
    }

    @Test func theAppComingForwardCountsOnlyForTheKeyWindow() {
        let notificationCenter = NotificationCenter()
        let (keyView, _) = Self.reportingView(in: KeyWindowStandIn(), notificationCenter: notificationCenter)
        let (otherView, _) = Self.reportingView(in: NSWindow(), notificationCenter: notificationCenter)
        var keyComings = 0
        var otherComings = 0
        keyView.onComeForward = { keyComings += 1 }
        otherView.onComeForward = { otherComings += 1 }

        notificationCenter.post(name: NSApplication.didBecomeActiveNotification, object: nil)

        #expect(keyComings == 1)
        #expect(otherComings == 0)
    }

    @Test func aViewMovedToAnotherWindowFollowsTheNewWindow() {
        let notificationCenter = NotificationCenter()
        let (view, firstWindow) = Self.reportingView(in: NSWindow(), notificationCenter: notificationCenter)
        let secondWindow = NSWindow()
        secondWindow.isReleasedWhenClosed = false
        secondWindow.contentView = view
        var comings = 0
        view.onComeForward = { comings += 1 }

        notificationCenter.post(name: NSWindow.didBecomeKeyNotification, object: firstWindow)
        #expect(comings == 0)
        notificationCenter.post(name: NSWindow.didBecomeKeyNotification, object: secondWindow)
        #expect(comings == 1)
    }

    private static func reportingView(
        in window: NSWindow, notificationCenter: NotificationCenter
    ) -> (WindowComingForwardReader.ReportingView, NSWindow) {
        window.isReleasedWhenClosed = false
        let view = WindowComingForwardReader.ReportingView(notificationCenter: notificationCenter)
        window.contentView = view
        return (view, window)
    }
}
