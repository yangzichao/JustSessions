import Foundation

struct UsageFormat {
    let locale: Locale

    func tokens(_ count: Int64) -> String {
        guard abs(count) >= 10_000 else { return self.count(count) }
        return count.formatted(.number.notation(.compactName).precision(.significantDigits(3)).locale(locale))
    }

    func count(_ count: Int64) -> String {
        count.formatted(.number.locale(locale))
    }

    func cost(_ dollars: Double) -> String {
        if dollars > 0, dollars < 0.01 { return "<" + currency(0.01, fractionLength: 2) }
        return currency(dollars, fractionLength: 2)
    }

    func axisCost(_ dollars: Double, largest: Double) -> String {
        currency(dollars, fractionLength: largest < 5 ? 2 : 0)
    }

    func credits(_ credits: Double) -> String {
        credits.formatted(.number.precision(.fractionLength(credits < 100 ? 2 : 0)).locale(locale))
    }

    func value(_ value: Double, of measure: UsageMeasure) -> String {
        switch measure {
        case .cost: cost(value)
        case .tokens: tokens(Int64(value))
        }
    }

    private func currency(_ dollars: Double, fractionLength: Int) -> String {
        dollars.formatted(.currency(code: "USD").precision(.fractionLength(fractionLength)).locale(locale))
    }
}
