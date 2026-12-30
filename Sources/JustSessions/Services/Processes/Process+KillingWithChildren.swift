import Darwin
import Foundation

extension Process {
    var leadsItsOwnProcessGroup: Bool { getpgid(processIdentifier) == processIdentifier }

    /// `leadsItsOwnProcessGroup` as read right after the start: a process that ended has no group to ask for.
    func killWithTheChildrenItStarted(leadsItsOwnProcessGroup: Bool) {
        if leadsItsOwnProcessGroup {
            kill(-processIdentifier, SIGKILL)
        } else if isRunning {
            kill(processIdentifier, SIGKILL)
        }
    }
}
