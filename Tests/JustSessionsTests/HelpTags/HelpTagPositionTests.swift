import CoreGraphics
import Testing

@testable import JustSessions

struct HelpTagPositionTests {
    private let window = CGSize(width: 1000, height: 700)
    private let tag = CGSize(width: 120, height: 20)

    private func origin(under anchor: CGRect) -> CGPoint {
        HelpTagPosition.origin(ofTagSized: tag, for: anchor, in: window, gap: 4, margin: 8)
    }

    @Test func aTagSitsCenteredBelowItsButton() {
        let button = CGRect(x: 400, y: 10, width: 28, height: 22)

        #expect(origin(under: button) == CGPoint(x: 354, y: 36))
    }

    @Test func aTagUnderAButtonByTheLeadingEdgeStaysInsideTheWindow() {
        let button = CGRect(x: 2, y: 4, width: 28, height: 22)

        #expect(origin(under: button).x == 8)
    }

    @Test func aTagUnderAButtonByTheTrailingEdgeStaysInsideTheWindow() {
        let button = CGRect(x: 960, y: 4, width: 28, height: 22)

        #expect(origin(under: button).x == 872)
    }

    @Test func aTagWithoutRoomBelowItsButtonGoesAbove() {
        let button = CGRect(x: 20, y: 660, width: 90, height: 30)

        #expect(origin(under: button).y == 636)
    }

    @Test func aTagWiderThanTheWindowStartsAtTheLeadingMargin() {
        let wideTag = CGSize(width: 1200, height: 20)
        let button = CGRect(x: 400, y: 10, width: 28, height: 22)

        let origin = HelpTagPosition.origin(ofTagSized: wideTag, for: button, in: window, gap: 4, margin: 8)

        #expect(origin.x == 8)
    }
}
