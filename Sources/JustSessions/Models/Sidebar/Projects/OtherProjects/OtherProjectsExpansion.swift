import Foundation

struct OtherProjectsExpansion: Equatable {
    private(set) var expandedHosts: Set<SessionHost> = []

    func isExpanded(on host: SessionHost) -> Bool {
        expandedHosts.contains(host)
    }

    mutating func toggle(on host: SessionHost) {
        if expandedHosts.remove(host) == nil {
            expandedHosts.insert(host)
        }
    }

    mutating func expand(on host: SessionHost) {
        expandedHosts.insert(host)
    }
}
