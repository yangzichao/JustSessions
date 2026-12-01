import SwiftUI

struct FilesPanelTabPicker: View {
    @Binding var selection: FilesPanelTab
    let changeCount: Int?

    @Namespace private var selectedSegmentNamespace

    var body: some View {
        HStack(spacing: 2) {
            segment(.files, title: "Files")
            segment(.changes, title: "Changes", count: changeCount)
        }
        .raisedSegmentTrack()
    }

    private func segment(_ tab: FilesPanelTab, title: LocalizedStringKey, count: Int? = nil) -> some View {
        RaisedSegmentButton(
            title: title, count: count, isSelected: selection == tab, selectedSegmentNamespace: selectedSegmentNamespace
        ) {
            selection = tab
        }
        .accessibilityIdentifier("filesPanel.tab.\(tab.rawValue)")
    }
}
