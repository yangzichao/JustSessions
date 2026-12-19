import SwiftUI

struct SettingsView: View {
    @Binding var selectedTab: SettingsTab
    let hosts: [SessionHost]
    let conversationStore: ConversationStore
    let languageStore: AppLanguageStore
    let tabReopeningSettingsStore: TabReopeningSettingsStore
    let launchAtLoginSettingsStore: LaunchAtLoginSettingsStore
    let tabCloseChoiceSettingsStore: TabCloseChoiceSettingsStore
    let plainTerminalCloseChoiceSettingsStore: PlainTerminalCloseChoiceSettingsStore
    let fileLinkClickSettingsStore: FileLinkClickSettingsStore
    let editorStore: ExternalEditorStore
    let appAppearanceStore: AppAppearanceStore
    let appThemeStore: AppThemeStore
    let terminalAppearanceStore: TerminalAppearanceStore
    let terminalEngineStore: TerminalEngineStore
    let terminalOptionKeyStore: TerminalOptionKeyStore
    let terminalCopyOnSelectStore: TerminalCopyOnSelectStore
    let notificationSettingsStore: SessionNotificationSettingsStore
    let onCheckForUpdates: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar(selectedTab: $selectedTab)
            SettingsTabPage {
                page
            }
            .id(selectedTab)
        }
        .background(ThemePalette.contentSurface)
    }

    @ViewBuilder
    private var page: some View {
        switch selectedTab {
        case .general:
            GeneralSettingsView(
                languageStore: languageStore,
                tabReopeningSettingsStore: tabReopeningSettingsStore,
                launchAtLoginSettingsStore: launchAtLoginSettingsStore
            )
        case .tabs:
            TabSettingsView(
                hosts: hosts,
                tabCloseChoiceSettingsStore: tabCloseChoiceSettingsStore,
                plainTerminalCloseChoiceSettingsStore: plainTerminalCloseChoiceSettingsStore,
                fileLinkClickSettingsStore: fileLinkClickSettingsStore,
                editorStore: editorStore
            )
        case .sidebar:
            SidebarSettingsView(store: conversationStore)
        case .notifications:
            NotificationSettingsView(settingsStore: notificationSettingsStore)
        case .phoneAccess:
            PhoneAccessSettingsView(service: .shared)
        case .appearance:
            AppearanceSettingsView(
                appAppearanceStore: appAppearanceStore,
                appThemeStore: appThemeStore,
                terminalAppearanceStore: terminalAppearanceStore
            )
        case .terminal:
            TerminalSettingsView(
                appearanceStore: terminalAppearanceStore,
                engineStore: terminalEngineStore,
                optionKeyStore: terminalOptionKeyStore,
                copyOnSelectStore: terminalCopyOnSelectStore,
                themeStore: appThemeStore
            )
        case .permissions:
            PermissionsSettingsView()
        case .help:
            HelpSettingsView()
        case .about:
            AboutSettingsView(onCheckForUpdates: onCheckForUpdates)
        case .releaseNotes:
            ReleaseNotesSettingsView(onShowAbout: { selectedTab = .about })
        }
    }
}
