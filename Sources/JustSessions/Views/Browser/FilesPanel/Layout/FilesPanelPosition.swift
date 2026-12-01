import SwiftUI

enum FilesPanelPosition: String {
    case right
    case bottom

    static let userDefaultsKey = "filesPanelPosition"

    var other: Self { self == .right ? .bottom : .right }

    var splitAxis: Axis { self == .right ? .vertical : .horizontal }

    var systemImage: String {
        switch self {
        case .right: "sidebar.right"
        case .bottom: "rectangle.bottomthird.inset.filled"
        }
    }
}

extension EnvironmentValues {
    @Entry var filesPanelPosition = FilesPanelPosition.right
}
