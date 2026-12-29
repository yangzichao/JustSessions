/// What a response's price depends on besides its model and token counts. Totals are kept apart by these, so a new price
/// list needs no session file read again.
struct UsagePricingConditions: Hashable, Sendable {
    /// Bounded by the prompt sizes at which any provider's long-context prices start.
    enum PromptSize: Int64, Comparable, Sendable {
        case upTo100K
        case upTo200K
        case upTo272K
        case over272K

        init(tokenCount: Int64) {
            switch tokenCount {
            case ...100_000: self = .upTo100K
            case ...200_000: self = .upTo200K
            case ...272_000: self = .upTo272K
            default: self = .over272K
            }
        }

        static func < (left: Self, right: Self) -> Bool { left.rawValue < right.rawValue }
    }

    enum Speed: Int64, Sendable {
        case standard
        case fast
        case ultrafast
    }

    var promptSize: PromptSize
    var speed: Speed = .standard
    var runsOnlyInTheUS = false
    var costIsRecorded = false
}

extension UsagePricingConditions {
    private static let speedShift: Int64 = 2
    private static let runsOnlyInTheUSBit: Int64 = 1 << 4
    private static let costIsRecordedBit: Int64 = 1 << 5

    var ledgerValue: Int64 {
        promptSize.rawValue | speed.rawValue << Self.speedShift
            | (runsOnlyInTheUS ? Self.runsOnlyInTheUSBit : 0) | (costIsRecorded ? Self.costIsRecordedBit : 0)
    }

    init(ledgerValue: Int64) {
        promptSize = PromptSize(rawValue: ledgerValue & 0b11) ?? .upTo100K
        speed = Speed(rawValue: ledgerValue >> Self.speedShift & 0b11) ?? .standard
        runsOnlyInTheUS = ledgerValue & Self.runsOnlyInTheUSBit != 0
        costIsRecorded = ledgerValue & Self.costIsRecordedBit != 0
    }
}
