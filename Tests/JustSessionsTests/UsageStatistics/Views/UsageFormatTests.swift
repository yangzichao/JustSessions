import Foundation
import Testing

@testable import JustSessions

struct UsageFormatTests {
    private let format = UsageFormat(locale: Locale(identifier: "en_US"))

    @Test(arguments: [(0, "0"), (9_999, "9,999"), (12_345, "12.3K"), (30_436_614_164, "30.4B")] as [(Int64, String)])
    func largeTokenCountsAreShortened(count: Int64, text: String) {
        #expect(format.tokens(count) == text)
    }

    @Test(arguments: [(0, "$0.00"), (0.004, "<$0.01"), (12.346, "$12.35"), (13_027.4, "$13,027.40")] as [(Double, String)])
    func aCostUnderACentIsNeverShownAsNothing(dollars: Double, text: String) {
        #expect(format.cost(dollars) == text)
    }
}
