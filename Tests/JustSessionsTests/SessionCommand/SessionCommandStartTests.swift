import Testing

@testable import JustSessions

struct SessionCommandStartTests {
    private let executable = "/Applications/JustSessions.app/Contents/MacOS/JustSessions"

    @Test(arguments: [[], ["-NSDocumentRevisionsDebugMode", "YES"], ["-ApplePersistenceIgnoreState", "YES"], ["-psn_0_12345"]])
    func theAppOpensAsUsual(arguments: [String]) {
        #expect(SessionCommand.words(in: [executable] + arguments) == nil)
    }

    @Test(arguments: [["sessions", "--json"], ["--help"], ["-h"], ["--version"], ["bogus"]])
    func aCommandRunsInstead(arguments: [String]) {
        #expect(SessionCommand.words(in: [executable] + arguments) == arguments)
    }

    @Test func aLinkNamedAfterTheCommandNeverOpensTheApp() {
        #expect(SessionCommand.words(in: ["justsessions"]) == [])
        #expect(SessionCommand.words(in: ["/usr/local/bin/justsessions", "-x"]) == ["-x"])
    }

    @Test func aWrongCommandEndsWithItsOwnStatus() async {
        let result = await SessionCommand.result(of: ["bogus"])
        #expect(result.exitStatus == .wrongUsage)
        #expect(result.output == nil)
        #expect(result.notes.first?.contains("bogus") == true)
    }
}
