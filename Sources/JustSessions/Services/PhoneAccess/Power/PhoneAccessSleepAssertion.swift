import Foundation
import IOKit.ps
import IOKit.pwr_mgt

@MainActor
final class PhoneAccessSleepAssertion {
    private var assertionID: IOPMAssertionID?

    func update(shouldHold: Bool) {
        let holds = shouldHold && Self.isOnPowerAdapter
        if holds, assertionID == nil {
            var newAssertionID = IOPMAssertionID(0)
            let result = IOPMAssertionCreateWithName(
                kIOPMAssertPreventUserIdleSystemSleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "JustSessions phone access" as CFString,
                &newAssertionID
            )
            if result == kIOReturnSuccess { assertionID = newAssertionID }
        } else if !holds, let heldAssertionID = assertionID {
            IOPMAssertionRelease(heldAssertionID)
            assertionID = nil
        }
    }

    static var isOnPowerAdapter: Bool {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
            let sourceType = IOPSGetProvidingPowerSourceType(snapshot)?.takeUnretainedValue()
        else { return true }
        return (sourceType as String) == kIOPMACPowerKey
    }
}
