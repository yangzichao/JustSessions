import Foundation

public struct PhoneWelcome: Codable, Equatable, Sendable {
    public let macName: String
    public let canType: Bool
    public let endpoints: [String]

    public init(macName: String, canType: Bool, endpoints: [String]) {
        self.macName = macName
        self.canType = canType
        self.endpoints = endpoints
    }
}

public struct PhonePairingGrant: Codable, Equatable, Sendable {
    public let deviceID: String
    public let token: String
    public let pushKey: Data
    public let welcome: PhoneWelcome

    public init(deviceID: String, token: String, pushKey: Data, welcome: PhoneWelcome) {
        self.deviceID = deviceID
        self.token = token
        self.pushKey = pushKey
        self.welcome = welcome
    }
}

public enum PhoneRefusal: String, Codable, Sendable {
    case notTrusted
    case pairingDeclined
    case viewOnly
    case sessionNotFound
    case terminalUnavailable
}
