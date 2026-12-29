import Foundation

/// Not in Caches: the counts of sessions that were deleted since can't be read again.
enum UsageLedgerLocation {
    static var standard: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(AppIdentity.currentBundleIdentifier)
            .appendingPathComponent("UsageStatistics", isDirectory: true)
            .appendingPathComponent("usage.sqlite")
    }
}
