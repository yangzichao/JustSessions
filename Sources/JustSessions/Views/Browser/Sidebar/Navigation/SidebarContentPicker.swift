import SwiftUI

struct SidebarContentPicker: View {
    @Binding var selection: SidebarContentMode
    let openTabCount: Int

    @Namespace private var selectedSegmentNamespace

    var body: some View {
        HStack(spacing: 2) {
            segment(.projects, title: "Projects")
            segment(.openTabs, title: "Open tabs", count: openTabCount)
        }
        .raisedSegmentTrack()
    }

    private func segment(_ mode: SidebarContentMode, title: LocalizedStringKey, count: Int? = nil) -> some View {
        RaisedSegmentButton(
            title: title, count: count, isSelected: selection == mode, selectedSegmentNamespace: selectedSegmentNamespace
        ) {
            selection = mode
        }
        .accessibilityIdentifier("sidebar.mode.\(mode.rawValue)")
        .onboardingTourStop(mode == .openTabs ? .openTabs : nil)
    }
}
