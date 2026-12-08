import Foundation
import JustSessionsPhoneProtocol

struct PhonePushRelayRequest: Codable, Equatable, Sendable {
    let pushToken: String
    let environment: PhonePushRegistration.Environment
    let ciphertext: String
}

enum PhonePushSender {
    static let relayURL = URL(string: "https://justsessions-push-relay.noether-lab.workers.dev/v1/push")!

    static func request(for content: PhonePushContent, to phone: PairedPhone) throws -> PhonePushRelayRequest? {
        guard let registration = phone.pushRegistration else { return nil }
        return PhonePushRelayRequest(
            pushToken: registration.deviceToken,
            environment: registration.environment,
            ciphertext: try content.sealed(with: phone.pushKey).base64EncodedString()
        )
    }

    static func send(_ relayRequest: PhonePushRelayRequest) async {
        var request = URLRequest(url: relayURL, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(relayRequest)
        _ = try? await URLSession.shared.data(for: request)
    }
}
