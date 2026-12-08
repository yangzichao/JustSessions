import AppKit

final class JustSessionsAppDelegate: NSObject, NSApplicationDelegate {
    /// `NSApp` does not exist yet while `JustSessionsApp` is created. Here it does, and no window is open, so the
    /// first window already opens in the saved appearance. Clicks on notifications need their handler this early too.
    ///
    /// The app's own tab bar holds its tabs, so a window has no macOS tab bar: shown with View → Show Tab Bar, it lay
    /// under the app's bar and the terminal's first row, invisible, and took every click there, such as on the × of
    /// Claude Code's diff panel. Turning tabbing off before the first window opens hides a bar shown before and removes
    /// the menu items.
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
        AppToolTipDelay.shorten()
        decideTipsFromSettingsSavedBeforeThisLaunch()
        AppAppearanceStore.shared.applyToApplication()
        SessionNotificationCenter.shared.startHandlingClicks()
    }

    @MainActor private func decideTipsFromSettingsSavedBeforeThisLaunch() {
        _ = OnboardingTipsStore.shared
        _ = RandomTipsStore.shared
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        GhosttyResourcesLaunchCheck.runIfAsked()
        LaunchCrashReportOffer.offerIfTheLastRunCrashed()
        ZoomInEqualsKey.startForwarding()
        SSHHostReachabilityResets.shared.start()
        HostAutoRefresher.shared.start()
        RemoteTabReconnector.shared.start()
        SSHPortForwards.shared.start()
        PhoneAccessService.shared.start()
        DispatchQueue.global(qos: .utility).async {
            SSHLoginConnections.closeLoginsOfEndedApps()
            SSHPortForwardConnection.closeConnectionsOfEndedApps()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        for store in WorkspaceWindowRegistry.shared.stores { store.prepareTabsForTermination() }
        SSHPortForwards.shared.endAll()
        PhoneAccessService.shared.stop()
        SSHLoginConnections.shared.disconnectAll()
    }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        WorkspaceDockMenu.shared.makeMenu()
    }
}
