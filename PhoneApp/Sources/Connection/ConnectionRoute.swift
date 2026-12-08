import Foundation

enum ConnectionRoute: Equatable, Hashable, Sendable {
    case localNetwork
    case tailscale
    case otherHost(String)

    static func classify(host: String) -> ConnectionRoute {
        let lowercasedHost = host.lowercased()
        if lowercasedHost.hasSuffix(".ts.net") || isTailscaleAddress(lowercasedHost) { return .tailscale }
        if lowercasedHost.hasSuffix(".local") || isPrivateLocalAddress(lowercasedHost) { return .localNetwork }
        return .otherHost(host)
    }

    private static func ipv4Octets(_ host: String) -> [Int]? {
        let parts = host.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return nil }
        let octets = parts.compactMap { Int($0) }.filter { (0...255).contains($0) }
        return octets.count == 4 ? octets : nil
    }

    private static func isTailscaleAddress(_ host: String) -> Bool {
        if host.hasPrefix("fd7a:115c:a1e0:") { return true }
        guard let octets = ipv4Octets(host) else { return false }
        return octets[0] == 100 && (64...127).contains(octets[1])
    }

    private static func isPrivateLocalAddress(_ host: String) -> Bool {
        if host.hasPrefix("fe80:") || host == "::1" { return true }
        guard let octets = ipv4Octets(host) else { return false }
        switch (octets[0], octets[1]) {
        case (10, _), (127, _), (192, 168), (169, 254): return true
        case (172, let second): return (16...31).contains(second)
        default: return false
        }
    }
}
