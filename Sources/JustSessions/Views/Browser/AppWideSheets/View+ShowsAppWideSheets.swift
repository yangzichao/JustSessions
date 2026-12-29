import SwiftUI

extension View {
    func showsAppWideSheets(
        _ sheet: Binding<AppWideSheet?>,
        store: ConversationStore,
        onCheckForUpdates: @escaping () -> Void
    ) -> some View {
        environment(\.showAppWideSheet, ShowAppWideSheetAction { sheet.wrappedValue = $0 })
            .background(AppWideSheetWindowRegistration(sheet: sheet))
            .sheet(item: sheet) { shownSheet in
                switch shownSheet {
                case .settingsPage:
                    SettingsSheet(
                        selectedTab: Binding(
                            get: { sheet.wrappedValue?.settingsTab ?? .general },
                            set: { sheet.wrappedValue = .settingsPage($0) }
                        ),
                        store: store,
                        onCheckForUpdates: onCheckForUpdates
                    )
                case .statistics:
                    StatisticsSheet(store: store)
                }
            }
            .dismissesOnClickOutside(item: sheet)
            .onAppear {
                if let sheetForThisWindow = AppWideSheetPresenters.takeSheetForNewWorkspaceWindow() {
                    sheet.wrappedValue = sheetForThisWindow
                }
            }
    }
}
