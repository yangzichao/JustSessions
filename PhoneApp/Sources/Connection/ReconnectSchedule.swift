import Foundation

enum ReconnectSchedule {
    private static let earlyWaits: [Duration] = [
        .milliseconds(500), .seconds(1), .seconds(2), .seconds(4), .seconds(8), .seconds(15), .seconds(30), .seconds(60),
    ]
    private static let roundsBeforeSlowWait = 12

    static func wait(afterFailedRounds failedRounds: Int) -> Duration {
        let index = max(failedRounds - 1, 0)
        if index < earlyWaits.count { return earlyWaits[index] }
        return failedRounds >= roundsBeforeSlowWait ? .seconds(90) : .seconds(60)
    }
}
