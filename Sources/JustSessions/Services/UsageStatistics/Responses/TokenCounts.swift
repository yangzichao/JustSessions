struct TokenCounts: Equatable, Sendable {
    var uncachedInput: Int64 = 0
    var cacheRead: Int64 = 0
    var cacheWrite: Int64 = 0
    var longLivedCacheWrite: Int64 = 0
    var output: Int64 = 0

    var prompt: Int64 { uncachedInput + cacheRead + allCacheWrites }
    var allCacheWrites: Int64 { cacheWrite + longLivedCacheWrite }
    var total: Int64 { prompt + output }

    static func += (counts: inout TokenCounts, added: TokenCounts) {
        counts.uncachedInput += added.uncachedInput
        counts.cacheRead += added.cacheRead
        counts.cacheWrite += added.cacheWrite
        counts.longLivedCacheWrite += added.longLivedCacheWrite
        counts.output += added.output
    }

    static func -= (counts: inout TokenCounts, removed: TokenCounts) {
        counts.uncachedInput -= removed.uncachedInput
        counts.cacheRead -= removed.cacheRead
        counts.cacheWrite -= removed.cacheWrite
        counts.longLivedCacheWrite -= removed.longLivedCacheWrite
        counts.output -= removed.output
    }
}
