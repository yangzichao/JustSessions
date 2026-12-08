public struct PhoneHello: Codable, Equatable, Sendable {
    public let deviceID: String
    public let token: String
    public let appVersion: String
    public let push: PhonePushRegistration?

    public init(deviceID: String, token: String, appVersion: String, push: PhonePushRegistration?) {
        self.deviceID = deviceID
        self.token = token
        self.appVersion = appVersion
        self.push = push
    }
}

public struct PhonePairingRequest: Codable, Equatable, Sendable {
    public let code: String
    public let deviceName: String
    public let push: PhonePushRegistration?

    public init(code: String, deviceName: String, push: PhonePushRegistration?) {
        self.code = code
        self.deviceName = deviceName
        self.push = push
    }
}
