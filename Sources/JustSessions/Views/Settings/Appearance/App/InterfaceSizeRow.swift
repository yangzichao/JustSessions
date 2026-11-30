import SwiftUI

struct InterfaceSizeRow: View {
    var interfaceSizeStore = InterfaceSizeStore.shared

    var body: some View {
        SettingsRow("Interface size") {
            SettingsSliderControl(
                value: Binding(
                    get: { interfaceSizeStore.scale },
                    set: { interfaceSizeStore.setScale($0) }
                ),
                range: InterfaceSizeStore.scaleRange,
                step: InterfaceSizeStore.scaleStep,
                accessibilityLabel: "Interface size"
            ) {
                Text(interfaceSizeStore.scale, format: .percent.precision(.fractionLength(0)))
            }
        }
    }
}
