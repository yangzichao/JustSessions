import Foundation
import JustSessionsPhoneProtocol

struct EstablishedControlChannel: Sendable {
    let channel: SecureMessageChannel
    let welcome: PhoneWelcome
}

enum ControlChannelError: Error {
    case closedBeforeWelcome
}

struct MacNoLongerTrustsPhone: DecisiveConnectionError {}

enum ControlChannelOpener {
    static let attemptTimeLimit: Duration = .seconds(10)

    static func open(candidate: ConnectionCandidate, macPublicKey: Data, hello: PhoneHello) async throws -> EstablishedControlChannel {
        try await withTimeLimit(attemptTimeLimit) {
            let channel = try await SecureMessageChannel.open(endpoint: candidate.endpoint, macPublicKey: macPublicKey)
            do {
                try channel.send(.hello(hello))
                for try await frame in channel.frames {
                    switch frame.decodedServerMessage() {
                    case .welcome(let welcome):
                        return EstablishedControlChannel(channel: channel, welcome: welcome)
                    case .refused(.notTrusted):
                        throw MacNoLongerTrustsPhone()
                    default:
                        continue
                    }
                }
                throw ControlChannelError.closedBeforeWelcome
            } catch {
                channel.close()
                throw error
            }
        }
    }
}
