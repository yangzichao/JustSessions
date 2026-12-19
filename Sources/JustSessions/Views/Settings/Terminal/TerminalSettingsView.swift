import SwiftUI

struct TerminalSettingsView: View {
    @ObservedObject var appearanceStore: TerminalAppearanceStore
    @ObservedObject var engineStore: TerminalEngineStore
    let optionKeyStore: TerminalOptionKeyStore
    let copyOnSelectStore: TerminalCopyOnSelectStore
    let themeStore: AppThemeStore

    var body: some View {
        SettingsPageLayout(title: "Terminal", accessory: { restoreDefaultsButton }) {
            TerminalAppearancePreview(engine: engineStore.engine, appearanceStore: appearanceStore, themeStore: themeStore)
                .id(engineStore.engine)
                .frame(height: InterfaceScale.points(120))
                .clipShape(RoundedRectangle(.panel))
                .overlay(RoundedRectangle(.panel).strokeBorder(ThemePalette.hairline))
                .allowsHitTesting(false)
                .accessibilityLabel("Terminal appearance preview")

            SettingsGroup("Colors") {
                TerminalColorSchemeRow(appearanceStore: appearanceStore)
                SettingsRowDivider()
                SettingsRow("Light or dark") {
                    ThemeSegmentedPicker(
                        "Light or dark",
                        selection: Binding(
                            get: { appearanceStore.preferences.mode },
                            set: { appearanceStore.setMode($0) }
                        ),
                        segments: TerminalAppearanceMode.allCases.map { mode in
                            ThemeSegment(value: mode, title: Text(mode.localizedDisplayName))
                        }
                    )
                    .fixedSize()
                    .disabled(!appearanceStore.preferences.colorVariants(appTheme: themeStore.resolvedTheme).hasLightAndDarkVersions)
                    .help("Picks the light or dark version of color schemes that have both.")
                }
                SettingsRowDivider()
                TerminalColorIntensityRow(appearanceStore: appearanceStore)
            }

            SettingsGroup("Font") {
                TerminalFontRow(appearanceStore: appearanceStore)
                SettingsRowDivider()
                SettingsRow("Size") {
                    SettingsSliderControl(
                        value: Binding(
                            get: { appearanceStore.preferences.fontSize },
                            set: { appearanceStore.setFontSize($0) }
                        ),
                        range: TerminalAppearancePreferences.fontSizeRange,
                        step: 1,
                        accessibilityLabel: "Font size"
                    ) {
                        Text("\(Int(appearanceStore.preferences.fontSize)) pt")
                    }
                }
            }

            SettingsGroup("Mouse") {
                TerminalCopyOnSelectRow(copyOnSelectStore: copyOnSelectStore)
            }

            SettingsGroup("Keyboard and engine") {
                TerminalOptionKeyRow(optionKeyStore: optionKeyStore)
                SettingsRowDivider()
                SettingsRow(
                    "Engine",
                    help: SettingsRowHelp(
                        title: "Terminal engine",
                        explanation: "Applies to tabs opened after you change it.",
                        accessibilityIdentifier: "settings.help.terminalEngine"
                    )
                ) {
                    ThemeSegmentedPicker(
                        "Engine",
                        selection: Binding(
                            get: { engineStore.engine },
                            set: { engineStore.setEngine($0) }
                        ),
                        segments: TerminalEngine.allCases.map { engine in
                            ThemeSegment(value: engine, title: Text(verbatim: engine.displayName))
                        }
                    )
                    .fixedSize()
                }
            }
        }
    }

    private var restoreDefaultsButton: some View {
        Button("Restore Defaults") { appearanceStore.restoreDefaults() }
            .buttonStyle(QuietBorderedButtonStyle())
            .controlSize(.small)
            .disabled(appearanceStore.preferences == TerminalAppearancePreferences())
            .help("Restores the terminal colors, font, and size.")
    }
}
