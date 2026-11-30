import SwiftUI

/// Keep every native scroll view mounted so switching lists retains their offsets and view state.
struct SidebarContentPanels<Projects: View, OpenTabs: View, Files: View>: View {
    let selection: SidebarContentMode
    @ViewBuilder let projects: () -> Projects
    @ViewBuilder let openTabs: () -> OpenTabs
    @ViewBuilder let files: () -> Files

    var body: some View {
        ZStack(alignment: .topLeading) {
            projects()
                .opacity(selection == .projects ? 1 : 0)
                .allowsHitTesting(selection == .projects)
                .disabled(selection != .projects)
                .accessibilityHidden(selection != .projects)
            openTabs()
                .opacity(selection == .openTabs ? 1 : 0)
                .allowsHitTesting(selection == .openTabs)
                .disabled(selection != .openTabs)
                .accessibilityHidden(selection != .openTabs)
            files()
                .opacity(selection == .files ? 1 : 0)
                .allowsHitTesting(selection == .files)
                .disabled(selection != .files)
                .accessibilityHidden(selection != .files)
        }
    }
}
