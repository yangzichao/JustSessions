import CoreGraphics
import Testing

@testable import JustSessions

struct TabBarEdgeFadeTests {
    private static let fullFade = TabBarEdgeFade.maximumWidth

    @Test func tabsThatFitDoNotFade() {
        let widths = TabBarEdgeFade.widths(tabsWidth: 300, visibleBounds: CGRect(x: -16, y: 0, width: 500, height: 30))
        #expect(widths == TabBarEdgeFade.Widths(leading: 0, trailing: 0))
    }

    @Test func tabsRunningPastTheEndFadeOutThere() {
        let widths = TabBarEdgeFade.widths(tabsWidth: 1_000, visibleBounds: CGRect(x: -16, y: 0, width: 500, height: 30))
        #expect(widths == TabBarEdgeFade.Widths(leading: 0, trailing: Self.fullFade))
    }

    @Test func tabsScrolledPastTheStartFadeOutThere() {
        let widths = TabBarEdgeFade.widths(tabsWidth: 1_000, visibleBounds: CGRect(x: 516, y: 0, width: 500, height: 30))
        #expect(widths == TabBarEdgeFade.Widths(leading: Self.fullFade, trailing: 0))
    }

    @Test func aFadeGrowsWithTheTabsItHides() {
        let widths = TabBarEdgeFade.widths(tabsWidth: 1_000, visibleBounds: CGRect(x: 5, y: 0, width: 990, height: 30))
        #expect(widths == TabBarEdgeFade.Widths(leading: 5, trailing: 5))
    }
}
