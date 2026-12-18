import Testing

@testable import JustSessions

struct MouseMovementReportTests {
    @Test(arguments: [
        ("\u{1B}[<35;61;29M", true), ("\u{1B}[<35;61;29M\u{1B}[<35;62;29M", true), ("\u{1B}[<39;61;29M", true), ("\u{1B}[<63;1;1M", true),
        ("\u{1B}[<32;61;29M", false), ("\u{1B}[<0;61;29M", false), ("\u{1B}[<0;61;29m", false), ("\u{1B}[<64;61;29M", false),
        ("\u{1B}[<35;61;29M\u{1B}[<0;61;29M", false), ("\u{1B}[<35;61;29Ma", false), ("\u{1B}", false), ("M", false), ("MM", false),
        ("", false),
    ])
    func onlyMovementWithNoButtonDownCounts(input: String, isMovement: Bool) {
        #expect(MouseMovementReport.isAll(of: Array(input.utf8)) == isMovement)
    }
}
