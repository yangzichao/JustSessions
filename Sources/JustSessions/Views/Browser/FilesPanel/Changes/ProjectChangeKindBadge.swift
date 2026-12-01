import SwiftUI

struct ProjectChangeKindBadge: View {
    let kind: ProjectChange.Kind

    var body: some View {
        Text(verbatim: letter)
            .font(ThemeFont.detail.weight(.semibold).monospaced())
            .foregroundStyle(color)
            .frame(width: InterfaceScale.points(14))
            .accessibilityHidden(true)
    }

    private var letter: String {
        switch kind {
        case .modified: "M"
        case .added: "A"
        case .deleted: "D"
        case .renamed: "R"
        case .copied: "C"
        case .typeChanged: "T"
        case .untracked: "U"
        case .conflicted: "!"
        }
    }

    private var color: AnyShapeStyle {
        switch kind {
        case .modified, .typeChanged: AnyShapeStyle(ThemePalette.warning)
        case .added, .untracked, .renamed, .copied: AnyShapeStyle(ThemePalette.live)
        case .deleted, .conflicted: AnyShapeStyle(ThemePalette.errorText)
        }
    }

    static func description(of kind: ProjectChange.Kind) -> Text {
        switch kind {
        case .modified: Text("Modified")
        case .added: Text("Added")
        case .deleted: Text("Deleted")
        case .renamed(let originalPath): Text("Renamed from \(originalPath)")
        case .copied(let originalPath): Text("Copied from \(originalPath)")
        case .typeChanged: Text("Type changed")
        case .untracked: Text("New, not yet added to Git")
        case .conflicted: Text("Conflicted")
        }
    }
}
