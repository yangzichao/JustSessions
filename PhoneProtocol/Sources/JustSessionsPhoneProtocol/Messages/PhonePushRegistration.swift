public struct PhonePushRegistration: Codable, Equatable, Sendable {
    public enum Environment: String, Codable, Sendable {
        case sandbox
        case production
    }

    public let deviceToken: String
    public let environment: Environment

    public init(deviceToken: String, environment: Environment) {
        self.deviceToken = deviceToken
        self.environment = environment
    }
}
