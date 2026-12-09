import LocalAuthentication
import Observation
import UIKit

@MainActor
@Observable
final class AppLockModel {
    static let requiresUnlockKey = "requireUnlock"

    private(set) var isLocked = false
    private(set) var isAuthenticating = false
    @ObservationIgnored private var protectedDataObserver: (any NSObjectProtocol)?

    init() {
        protectedDataObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.protectedDataWillBecomeUnavailableNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.lockIfRequired() }
        }
    }

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [requiresUnlockKey: true])
    }

    func lockIfRequired() {
        if UserDefaults.standard.bool(forKey: Self.requiresUnlockKey) { isLocked = true }
    }

    func unlock() async {
        guard isLocked, !isAuthenticating else { return }
        isAuthenticating = true
        defer { isAuthenticating = false }
        let context = LAContext()
        var policyError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &policyError) else {
            isLocked = false
            return
        }
        let reason = String(localized: "Unlock your sessions")
        if (try? await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)) == true { isLocked = false }
    }
}
