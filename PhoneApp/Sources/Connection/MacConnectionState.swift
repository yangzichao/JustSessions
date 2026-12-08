import Foundation

enum MacConnectionState: Equatable {
    case connecting
    case connected(ConnectionRoute)
    case unreachable
    case notTrusted

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }
}
