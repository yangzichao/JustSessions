import Foundation

struct SessionCatalogCustomizations: Sendable {
    var titles = ConversationTitleAliases()
    var archivedSessions = ArchivedSessions()
    var hiddenProviders = HiddenConversationProviders()
    var remoteHosts: [String] = []

    static func saved(in userDefaults: UserDefaults = .standard) -> SessionCatalogCustomizations {
        SessionCatalogCustomizations(
            titles: .load(from: userDefaults), archivedSessions: .load(from: userDefaults), hiddenProviders: .load(from: userDefaults),
            remoteHosts: RemoteHostList.load(from: userDefaults).hosts)
    }
}
