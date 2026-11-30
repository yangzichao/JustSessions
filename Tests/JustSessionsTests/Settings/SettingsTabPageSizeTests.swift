import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct SettingsTabPageSizeTests {
    @Test func everySettingsPageButHelpAndTheLookPagesFitsWithoutScrolling() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }

        let tabs: [(name: String, content: AnyView)] = [
            (
                "General",
                AnyView(
                    GeneralSettingsView(
                        languageStore: AppLanguageStore(userDefaults: settings.userDefaults),
                        tabReopeningSettingsStore: TabReopeningSettingsStore(userDefaults: settings.userDefaults),
                        launchAtLoginSettingsStore: LaunchAtLoginSettingsStore()
                    ))
            ),
            (
                "Tabs",
                AnyView(
                    TabSettingsView(
                        hosts: [.thisMac, .ssh("devbox")],
                        tabCloseChoiceSettingsStore: TabCloseChoiceSettingsStore(userDefaults: settings.userDefaults),
                        plainTerminalCloseChoiceSettingsStore: PlainTerminalCloseChoiceSettingsStore(userDefaults: settings.userDefaults),
                        fileLinkClickSettingsStore: FileLinkClickSettingsStore(userDefaults: settings.userDefaults),
                        editorStore: ExternalEditorStore { _ in nil }
                    ))
            ),
            (
                "Sidebar",
                AnyView(
                    SidebarSettingsView(
                        store: ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
                    ))
            ),
            (
                "Notifications",
                AnyView(NotificationSettingsView(settingsStore: SessionNotificationSettingsStore(userDefaults: settings.userDefaults)))
            ),
            ("About", AnyView(AboutSettingsView(onCheckForUpdates: {}))),
            ("Permissions", AnyView(PermissionsSettingsView())),
        ]

        for tab in tabs {
            let contentHeight = fittingHeight(of: tab.content)
            #expect(
                contentHeight <= SettingsTabPageMetrics.size.height,
                "The \(tab.name) tab is \(contentHeight) pt tall, taller than the \(SettingsTabPageMetrics.size.height) pt page"
            )
        }
    }

    private func fittingHeight(of tabContent: AnyView) -> CGFloat {
        _ = NSApplication.shared
        let hostingView = NSHostingView(
            rootView:
                tabContent
                .padding(SettingsTabPageMetrics.contentPadding)
                .frame(width: SettingsTabPageMetrics.size.width))
        hostingView.layoutSubtreeIfNeeded()
        return hostingView.fittingSize.height
    }
}
