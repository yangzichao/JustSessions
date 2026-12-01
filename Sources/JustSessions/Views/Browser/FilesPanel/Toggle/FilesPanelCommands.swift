import SwiftUI

struct FilesPanelCommands: Commands {
    @ObservedObject private var languageStore = AppLanguageStore.shared
    @FocusedBinding(\.isFilesPanelShown) private var isFilesPanelShown
    @AppStorage(FilesPanelPosition.userDefaultsKey) private var filesPanelPosition = FilesPanelPosition.right

    var body: some Commands {
        CommandGroup(before: .sidebar) {
            Button(
                AppLocalization.string(isFilesPanelShown == true ? "Hide Files" : "Show Files", language: languageStore.language)
            ) {
                isFilesPanelShown?.toggle()
            }
            .keyboardShortcut("b", modifiers: [.command, .option])
            .disabled(isFilesPanelShown == nil)
            Button(
                AppLocalization.string(
                    filesPanelPosition == .right ? "Move Files to Bottom" : "Move Files to Right", language: languageStore.language)
            ) {
                filesPanelPosition = filesPanelPosition.other
            }
        }
    }
}
