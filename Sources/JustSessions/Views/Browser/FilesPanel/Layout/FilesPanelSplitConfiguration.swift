import SwiftUI

@MainActor
struct FilesPanelSplitConfiguration {
    let savedTopFractionKey: String
    let defaultTopFraction: Double
    let minimumTopHeight: CGFloat
    let minimumBottomHeight: CGFloat
    let handleAccessibilityLabel: LocalizedStringKey

    static var listAndDiff: Self {
        Self(
            savedTopFractionKey: "filesPanelTreeFraction", defaultTopFraction: 0.4, minimumTopHeight: InterfaceScale.points(96),
            minimumBottomHeight: InterfaceScale.points(160), handleAccessibilityLabel: "File list height")
    }

    static var tabGroups: Self {
        Self(
            savedTopFractionKey: "filesPanelTabGroupFraction", defaultTopFraction: 0.5, minimumTopHeight: InterfaceScale.points(120),
            minimumBottomHeight: InterfaceScale.points(120), handleAccessibilityLabel: "Upper tab group height")
    }
}
