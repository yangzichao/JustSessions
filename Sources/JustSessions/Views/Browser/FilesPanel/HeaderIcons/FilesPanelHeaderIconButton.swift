import SwiftUI

struct FilesPanelHeaderIconButton: View {
    let systemImage: String
    let label: LocalizedStringKey
    var helpText: LocalizedStringKey?
    var isOn = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            FilesPanelHeaderIcon(systemImage: systemImage, isOn: isOn)
        }
        .buttonStyle(ThemePlainButtonStyle())
        .helpTag(helpText ?? label)
        .accessibilityLabel(Text(label))
    }
}
