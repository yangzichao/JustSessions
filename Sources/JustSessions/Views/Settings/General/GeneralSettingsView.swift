import SwiftUI

struct GeneralSettingsView: View {
    @ObservedObject var languageStore: AppLanguageStore
    let tabReopeningSettingsStore: TabReopeningSettingsStore
    let launchAtLoginSettingsStore: LaunchAtLoginSettingsStore

    var body: some View {
        SettingsPageLayout(title: "General") {
            SettingsGroup {
                SettingsRow("Interface language") {
                    Picker(
                        "Interface language",
                        selection: Binding(
                            get: { languageStore.language },
                            set: { languageStore.setLanguage($0) }
                        )
                    ) {
                        ForEach(languageStore.choices) { language in
                            if language == .followSystem {
                                Text("Follow System").tag(language)
                            } else {
                                Text(verbatim: language.nativeName).tag(language)
                            }
                        }
                    }
                    .labelsHidden()
                    .fixedSize()
                    .accessibilityIdentifier("settings.interfaceLanguage")
                }
            }

            StartupSettingsSection(
                launchAtLoginSettingsStore: launchAtLoginSettingsStore,
                tabReopeningSettingsStore: tabReopeningSettingsStore
            )
        }
    }
}
