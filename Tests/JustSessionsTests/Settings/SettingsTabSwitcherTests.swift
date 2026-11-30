import Testing

@testable import JustSessions

struct SettingsTabSwitcherTests {
    @Test func theSidebarLeavesOutReleaseNotesAndKeepsAboutSelectedForIt() {
        #expect(!SettingsTab.sidebarTabs.contains(.releaseNotes))
        #expect(SettingsTab.sidebarTabs == SettingsTab.allCases.filter { $0 != .releaseNotes })
        #expect(SettingsTab.releaseNotes.sidebarTab == .about)
        for tab in SettingsTab.sidebarTabs {
            #expect(tab.sidebarTab == tab)
        }
    }
}
