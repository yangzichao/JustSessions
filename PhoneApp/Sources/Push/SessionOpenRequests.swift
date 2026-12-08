import Foundation
import Observation

@MainActor
@Observable
final class SessionOpenRequests {
    static let shared = SessionOpenRequests()

    var pendingSessionID: String?
}
