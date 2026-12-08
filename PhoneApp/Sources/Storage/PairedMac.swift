import Foundation

struct PairedMac: Codable, Equatable, Sendable {
    var macName: String
    var port: UInt16
    var macPublicKey: Data
    var pairingAddresses: [String]
    var welcomeEndpoints: [String]
    var deviceID: String
    var token: String
    var pushKey: Data
    var canType: Bool

    var knownAddresses: [String] {
        var seen = Set<String>()
        return (welcomeEndpoints + pairingAddresses).filter { seen.insert($0).inserted }
    }
}
