import SwiftUI

struct AppAppearanceModePicker: View {
    @ObservedObject var appAppearanceStore: AppAppearanceStore

    var body: some View {
        ThemeSegmentedPicker(
            "Appearance",
            selection: Binding(
                get: { appAppearanceStore.mode },
                set: { appAppearanceStore.setMode($0) }
            ),
            segments: AppAppearanceMode.allCases.map { mode in
                ThemeSegment(value: mode, title: Text(mode.localizedDisplayName))
            }
        )
        .fixedSize()
    }
}
