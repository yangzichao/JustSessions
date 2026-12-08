import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
    case general
    case tabs
    case sidebar
    case notifications
    case phoneAccess
    case appearance
    case terminal
    case permissions
    case help
    case about
    case releaseNotes

    static let sidebarGroups: [[SettingsTab]] = [
        [.general, .tabs, .sidebar, .notifications, .phoneAccess],
        [.appearance, .terminal],
        [.permissions],
        [.help, .about],
    ]

    static var sidebarTabs: [SettingsTab] { sidebarGroups.flatMap { $0 } }

    var id: String { rawValue }

    var sidebarTab: SettingsTab {
        self == .releaseNotes ? .about : self
    }

    var title: LocalizedStringKey {
        switch self {
        case .general: "General"
        case .tabs: "Tabs"
        case .sidebar: "Sidebar"
        case .notifications: "Notifications"
        case .phoneAccess: "Phone access"
        case .appearance: "Appearance"
        case .terminal: "Terminal"
        case .permissions: "Permissions"
        case .help: "Help"
        case .about: "About"
        case .releaseNotes: "Release notes"
        }
    }

    var symbolName: String {
        switch self {
        case .general: "gearshape"
        case .tabs: "rectangle.on.rectangle"
        case .sidebar: "sidebar.left"
        case .notifications: "bell"
        case .phoneAccess: "iphone"
        case .appearance: "circle.lefthalf.filled"
        case .terminal: "terminal"
        case .permissions: "hand.raised"
        case .help: "questionmark.circle"
        case .about, .releaseNotes: "info.circle"
        }
    }
}
