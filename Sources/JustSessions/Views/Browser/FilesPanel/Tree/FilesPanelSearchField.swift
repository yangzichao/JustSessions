import SwiftUI

struct FilesPanelSearchField: View {
    @Binding var text: String
    let projectName: String
    let sshDestination: String?

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(ThemePalette.secondaryText)
            TextField(text: $text, prompt: prompt) { prompt }
                .textFieldStyle(.plain)
                .onExitCommand { text = "" }
                .accessibilityLabel("Search the project's file names")
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(ThemePlainButtonStyle(horizontalPadding: 2, verticalPadding: 2))
                .foregroundStyle(ThemePalette.tertiaryText)
                .helpTag("Clear search")
                .accessibilityLabel("Clear search")
            }
        }
        .font(ThemeFont.callout)
        .padding(.horizontal, 8)
        .frame(height: InterfaceScale.points(26))
        .background(ThemePalette.trackFill, in: RoundedRectangle(.control))
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    private var prompt: Text {
        if let sshDestination {
            Text("Search \(projectName) on \(sshDestination)")
        } else {
            Text("Search \(projectName)")
        }
    }
}
