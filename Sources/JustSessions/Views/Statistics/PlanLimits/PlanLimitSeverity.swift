import SwiftUI

enum PlanLimitSeverity: Equatable {
    case normal
    case nearlyUsedUp
    case usedUp

    private static let nearlyUsedUpFraction = 0.8

    init(usedFraction: Double) {
        self =
            switch usedFraction {
            case 1...: .usedUp
            case Self.nearlyUsedUpFraction...: .nearlyUsedUp
            default: .normal
            }
    }

    var textColor: ThemeColor {
        switch self {
        case .normal: ThemePalette.ink
        case .nearlyUsedUp: ThemePalette.warningText
        case .usedUp: ThemePalette.errorText
        }
    }

    var barFill: AnyShapeStyle {
        AnyShapeStyle(self == .normal ? ThemePalette.secondaryText : textColor)
    }
}
