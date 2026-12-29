import Foundation

enum ClaudeUsageLine {
    static func reply(
        _ id: String, at timestamp: String = "2026-12-01T10:00:00.000Z", model: String = "claude-opus-5-6", input: Int = 100,
        cacheRead: Int = 0, cacheWrite: Int = 0, longLivedCacheWrite: Int = 0, output: Int = 10, moreUsage: String = ""
    ) -> String {
        #"{"type":"assistant","timestamp":"\#(timestamp)","message":{"id":"\#(id)","model":"\#(model)","content":[],"usage":"#
            + #"{"input_tokens":\#(input),"cache_read_input_tokens":\#(cacheRead),"#
            + #""cache_creation_input_tokens":\#(cacheWrite + longLivedCacheWrite),"#
            + #""cache_creation":{"ephemeral_1h_input_tokens":\#(longLivedCacheWrite)},"output_tokens":\#(output)\#(moreUsage)}}}"# + "\n"
    }

    static func prompt(_ text: String) -> String {
        #"{"type":"user","timestamp":"2026-12-01T10:00:00.000Z","message":{"role":"user","content":"\#(text)"}}"# + "\n"
    }
}

extension URL {
    func append(_ text: String) throws {
        let handle = try FileHandle(forWritingTo: self)
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(text.utf8))
    }
}
