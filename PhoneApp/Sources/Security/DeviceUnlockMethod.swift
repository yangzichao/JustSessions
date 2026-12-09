import LocalAuthentication
import SwiftUI

enum DeviceUnlockMethod {
    case faceID
    case touchID
    case passcodeOnly

    static var current: DeviceUnlockMethod {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return .faceID
        case .touchID: return .touchID
        default: return .passcodeOnly
        }
    }

    var requireToggleLabel: LocalizedStringKey {
        switch self {
        case .faceID: "Require Face ID"
        case .touchID: "Require Touch ID"
        case .passcodeOnly: "Require passcode"
        }
    }

    var unlockSymbolName: String {
        switch self {
        case .faceID: "faceid"
        case .touchID: "touchid"
        case .passcodeOnly: "lock.open"
        }
    }

    func lockExplanation(deviceModel: String) -> LocalizedStringKey {
        switch self {
        case .faceID: "JustSessions locks when your \(deviceModel) locks, and Face ID or your passcode opens it again."
        case .touchID: "JustSessions locks when your \(deviceModel) locks, and Touch ID or your passcode opens it again."
        case .passcodeOnly: "JustSessions locks when your \(deviceModel) locks, and your passcode opens it again."
        }
    }
}
