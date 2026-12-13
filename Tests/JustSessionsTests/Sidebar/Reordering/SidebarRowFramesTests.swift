import CoreGraphics
import Testing

@testable import JustSessions

@MainActor
struct SidebarRowFramesTests {
    @Test func rowsScrolledAwayAndBackReportTheirFramesAgain() async throws {
        let fixture = try HostedSidebarFixture()
        defer { fixture.close() }
        try await fixture.settle()
        let framesAtTop = fixture.rowFrames.framesByRowID
        #expect(!framesAtTop.isEmpty)

        try await fixture.turnWheelOverProjectList(by: -100, turns: 8)
        try await fixture.settle()
        #expect(fixture.rowFrames.framesByRowID != framesAtTop)
        try await fixture.turnWheelOverProjectList(by: 100, turns: 12)
        try await fixture.settle { fixture.rowFrames.framesByRowID == framesAtTop }

        #expect(fixture.rowFrames.framesByRowID == framesAtTop)
    }
}
