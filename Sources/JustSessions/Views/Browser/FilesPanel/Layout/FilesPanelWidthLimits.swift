import CoreGraphics

@MainActor
enum FilesPanelWidthLimits {
    static let minimumContentWidth: CGFloat = 400
    static let dividerThickness: CGFloat = 1
    private static let minimumPanelWidthAtDefaultInterfaceSize: CGFloat = 260

    static var minimumPanelWidth: CGFloat {
        minimumPanelWidthAtDefaultInterfaceSize * max(InterfaceScale.factor, CGFloat(InterfaceSizeStore.defaultScale))
    }

    static var narrowestAreaWithPanelAtRight: CGFloat {
        minimumContentWidth + dividerThickness + minimumPanelWidth
    }
}
