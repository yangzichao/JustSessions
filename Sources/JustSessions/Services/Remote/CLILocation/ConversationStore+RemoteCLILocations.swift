import Foundation

extension ConversationStore {
    func applyKeptRemoteCLILocations() {
        let keptPaths = RemoteHostInstalledCLIPaths.load(from: userDefaults)
        for host in remoteHostList.hosts {
            let locations = keptPaths.locations(on: host)
            if !locations.isEmpty { RemoteHostCLILocations.shared.setLocations(locations, on: host) }
        }
    }

    func applyRemoteCLILocations(_ locations: [ConversationProvider: RemoteCLILocation], on host: String) {
        RemoteHostCLILocations.shared.setLocations(locations, on: host)
        setInstalledProviders(Set(locations.keys), on: .ssh(host))
        guard keepInstalledCLIPaths(from: locations, on: host) else { return }
        for store in windowRegistry.stores {
            store.remakeTabsWaitingToBeShown(on: .ssh(host))
        }
    }

    func forgetRemoteCLILocations(on host: String) {
        installedProvidersByHost.removeValue(forKey: .ssh(host))
        RemoteHostCLILocations.shared.forgetLocations(on: host)
        _ = keepInstalledCLIPaths(from: [:], on: host)
    }

    private func keepInstalledCLIPaths(from locations: [ConversationProvider: RemoteCLILocation], on host: String) -> Bool {
        let keptPaths = RemoteHostInstalledCLIPaths.load(from: userDefaults)
        var paths = keptPaths
        paths.setLocations(locations, on: host)
        guard paths != keptPaths else { return false }
        paths.save(to: userDefaults)
        return true
    }
}
