import Foundation
import JustSessionsPhoneProtocol

struct PushRegistrationStore {
    private static let deviceTokenKey = "pushDeviceToken"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    static var environment: PhonePushRegistration.Environment {
        #if DEBUG
            .sandbox
        #else
            .production
        #endif
    }

    var registration: PhonePushRegistration? {
        guard let token = defaults.string(forKey: Self.deviceTokenKey) else { return nil }
        return PhonePushRegistration(deviceToken: token, environment: Self.environment)
    }

    func save(deviceToken: Data) {
        defaults.set(deviceToken.map { String(format: "%02x", $0) }.joined(), forKey: Self.deviceTokenKey)
    }
}
