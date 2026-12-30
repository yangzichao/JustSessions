import Foundation
import Testing

@testable import JustSessions

struct LinkedExecutableTests {
    @Test func aLinkLeadsToTheAppAndTheAppToNothingElse() throws {
        let root = try makeTemporaryDirectory().resolvingSymlinksInPath()
        defer { try? FileManager.default.removeItem(at: root) }
        let executable = root.appendingPathComponent("JustSessions")
        let link = root.appendingPathComponent("justsessions-link")
        try Data().write(to: executable)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: executable)
        let realPath = try #require(LinkedExecutable.target(ofLinkAt: link.path))

        #expect(realPath.hasSuffix("/JustSessions"))
        #expect(LinkedExecutable.target(ofLinkAt: realPath) == nil)
    }
}
