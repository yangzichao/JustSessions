import SwiftUI

struct KeepOnTopCommands: Commands {
    @ObservedObject private var languageStore = AppLanguageStore.shared
    @ObservedObject private var windowsKeptOnTop = WindowsKeptOnTop.shared

    var body: some Commands {
        CommandGroup(after: .windowSize) {
            Toggle(
                AppLocalization.string("Keep on Top", language: languageStore.language),
                isOn: Binding(
                    get: { windowsKeptOnTop.isFrontWindowKeptOnTop == true },
                    set: { windowsKeptOnTop.setFrontWindowKeptOnTop($0) }
                )
            )
            .disabled(windowsKeptOnTop.isFrontWindowKeptOnTop == nil)
        }
    }
}
