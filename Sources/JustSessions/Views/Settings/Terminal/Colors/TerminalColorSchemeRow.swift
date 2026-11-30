import SwiftUI

struct TerminalColorSchemeRow: View {
    @ObservedObject var appearanceStore: TerminalAppearanceStore
    @State private var importError: TerminalColorsImportError?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsRow(
                "Color scheme",
                help: SettingsRowHelp(
                    title: "Terminal colors",
                    explanation: "Applies immediately to all terminals. Some CLI apps use their own colors.",
                    accessibilityIdentifier: "settings.help.terminalColors"
                )
            ) {
                HStack(spacing: 8) {
                    Picker(
                        "Colors",
                        selection: Binding(
                            get: { appearanceStore.preferences.colorChoice },
                            set: { appearanceStore.setColorChoice($0) }
                        )
                    ) {
                        Text("Match app theme").tag(TerminalColorChoice.matchAppTheme)
                        Divider()
                        ForEach(TerminalColorPreset.allCases) { preset in
                            Text(verbatim: preset.displayName).tag(TerminalColorChoice.preset(preset))
                        }
                        if let importedColors = appearanceStore.preferences.importedColors {
                            Divider()
                            Text("\(importedColors.sourceName) (imported)").tag(TerminalColorChoice.imported)
                        }
                    }
                    .labelsHidden()
                    .fixedSize()

                    TerminalColorsImportMenu { result in
                        switch result {
                        case .success(let importedColors):
                            importError = nil
                            appearanceStore.useImportedColors(importedColors)
                        case .failure(let error):
                            importError = error
                        }
                    }
                }
            }
            if let importError {
                Text(importError.localizedMessage)
                    .font(ThemeFont.detail)
                    .foregroundStyle(ThemePalette.errorText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, SettingsRowMetrics.horizontalPadding)
                    .padding(.bottom, SettingsRowMetrics.verticalPadding)
            }
        }
    }
}
