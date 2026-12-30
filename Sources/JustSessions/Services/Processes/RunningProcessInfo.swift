import Darwin
import Foundation

enum RunningProcessInfo {
    static func isRunning(_ processID: Int32) -> Bool {
        guard processID > 0 else { return false }
        return kill(processID, 0) == 0 || errno == EPERM
    }

    static func startDate(of processID: Int32) -> Date? {
        guard let startTime = processEntry(of: processID)?.kp_proc.p_un.__p_starttime else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(startTime.tv_sec) + TimeInterval(startTime.tv_usec) / 1_000_000)
    }

    static func ancestors(of processID: Int32) -> [Int32] {
        var ancestors: [Int32] = []
        var processID = processID
        while let parent = processEntry(of: processID)?.kp_eproc.e_ppid, parent > 1, !ancestors.contains(parent) {
            ancestors.append(parent)
            processID = parent
        }
        return ancestors
    }

    private static func processEntry(of processID: Int32) -> kinfo_proc? {
        guard processID > 0 else { return nil }
        var request: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, processID]
        var entry = kinfo_proc()
        var byteCount = MemoryLayout<kinfo_proc>.stride
        // A process that does not exist reads as success with no bytes.
        guard sysctl(&request, u_int(request.count), &entry, &byteCount, nil, 0) == 0, byteCount > 0 else { return nil }
        return entry
    }
}
