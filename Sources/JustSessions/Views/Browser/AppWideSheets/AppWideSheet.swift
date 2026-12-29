enum AppWideSheet: Identifiable, Equatable {
    case settingsPage(SettingsTab)
    case statistics

    static let settings = AppWideSheet.settingsPage(.general)
    static let help = AppWideSheet.settingsPage(.help)
    static let releaseNotes = AppWideSheet.settingsPage(.releaseNotes)

    var id: String {
        switch self {
        case .settingsPage: "settings"
        case .statistics: "statistics"
        }
    }

    var settingsTab: SettingsTab? {
        guard case .settingsPage(let tab) = self else { return nil }
        return tab
    }
}
