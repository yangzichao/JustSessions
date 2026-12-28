import Foundation

struct RemoteHostInstalledCLIPaths: Equatable {
    static let userDefaultsKey = "remoteHostInstalledCLIPaths"

    private var pathsByHost: [String: [String: String]] = [:]

    static func load(from userDefaults: UserDefaults) -> RemoteHostInstalledCLIPaths {
        var paths = RemoteHostInstalledCLIPaths()
        paths.pathsByHost = userDefaults.dictionary(forKey: userDefaultsKey) as? [String: [String: String]] ?? [:]
        return paths
    }

    func save(to userDefaults: UserDefaults) {
        userDefaults.set(pathsByHost, forKey: Self.userDefaultsKey)
    }

    func locations(on host: String) -> [ConversationProvider: RemoteCLILocation] {
        var locations: [ConversationProvider: RemoteCLILocation] = [:]
        for (providerName, path) in pathsByHost[host] ?? [:] {
            if let provider = ConversationProvider(rawValue: providerName) { locations[provider] = .installed(path: path) }
        }
        return locations
    }

    mutating func setLocations(_ locations: [ConversationProvider: RemoteCLILocation], on host: String) {
        var paths: [String: String] = [:]
        for case (let provider, .installed(let path)) in locations { paths[provider.rawValue] = path }
        pathsByHost[host] = paths.isEmpty ? nil : paths
    }
}
