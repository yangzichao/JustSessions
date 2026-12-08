import Foundation
import Network

struct ConnectionCandidate: Hashable, Sendable {
    let host: String
    let port: UInt16
    let route: ConnectionRoute

    var endpoint: NWEndpoint {
        .url(webSocketURL)
    }

    var webSocketURL: URL {
        let urlHost = host.contains(":") ? "[\(host.replacingOccurrences(of: "%", with: "%25"))]" : host
        return URL(string: "ws://\(urlHost):\(port)/") ?? URL(string: "ws://127.0.0.1:\(port)/")!
    }

    static func address(_ host: String, port: UInt16) -> ConnectionCandidate {
        ConnectionCandidate(host: host, port: port, route: .classify(host: host))
    }

    static func candidates(bonjourServices: [BonjourResolvedService], addresses: [String], port: UInt16) -> [ConnectionCandidate] {
        let bonjourCandidates = bonjourServices.map { ConnectionCandidate(host: $0.host, port: $0.port, route: .localNetwork) }
        let addressCandidates = addresses.map { address($0, port: port) }
        var seen = Set<String>()
        return (bonjourCandidates + addressCandidates).filter { seen.insert("\($0.host):\($0.port)").inserted }
    }
}
