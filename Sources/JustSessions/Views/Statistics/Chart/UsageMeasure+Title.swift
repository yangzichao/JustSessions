import SwiftUI

extension UsageMeasure {
    var title: LocalizedStringKey {
        switch self {
        case .cost: "Cost"
        case .tokens: "Tokens"
        }
    }
}
