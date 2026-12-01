import SwiftUI

@MainActor
struct FilesPanelSplitConfiguration {
    struct Arrangement {
        let savedFirstFractionKey: String
        let defaultFirstFraction: Double
        let minimumFirstSize: CGFloat
        let minimumSecondSize: CGFloat
        let handleAccessibilityLabel: LocalizedStringKey
    }

    let stacked: Arrangement
    let sideBySide: Arrangement

    func arrangement(along axis: Axis) -> Arrangement {
        axis == .vertical ? stacked : sideBySide
    }

    static var listAndDiff: Self {
        Self(
            stacked: Arrangement(
                savedFirstFractionKey: "filesPanelTreeFraction", defaultFirstFraction: 0.4, minimumFirstSize: InterfaceScale.points(96),
                minimumSecondSize: InterfaceScale.points(160), handleAccessibilityLabel: "File list height"),
            sideBySide: Arrangement(
                savedFirstFractionKey: "filesPanelTreeWidthFraction", defaultFirstFraction: 0.3,
                minimumFirstSize: InterfaceScale.points(200), minimumSecondSize: InterfaceScale.points(320),
                handleAccessibilityLabel: "File list width"))
    }

    static var tabGroups: Self {
        Self(
            stacked: Arrangement(
                savedFirstFractionKey: "filesPanelTabGroupFraction", defaultFirstFraction: 0.5,
                minimumFirstSize: InterfaceScale.points(120), minimumSecondSize: InterfaceScale.points(120),
                handleAccessibilityLabel: "Upper tab group height"),
            sideBySide: Arrangement(
                savedFirstFractionKey: "filesPanelTabGroupWidthFraction", defaultFirstFraction: 0.5,
                minimumFirstSize: InterfaceScale.points(240), minimumSecondSize: InterfaceScale.points(240),
                handleAccessibilityLabel: "Left tab group width"))
    }
}
