import SwiftUI

struct ProjectChangesSummary: View {
    let changes: ProjectChanges

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "arrow.triangle.branch")
                .font(ThemeFont.glyph(.control))
                .foregroundStyle(ThemePalette.secondaryText)
            branchTitle
                .font(ThemeFont.callout.weight(.medium))
                .lineLimit(1)
                .truncationMode(.middle)
            if let upstreamDistance {
                Text(verbatim: upstreamDistance)
                    .font(ThemeFont.detail.monospacedDigit())
                    .foregroundStyle(ThemePalette.secondaryText)
                    .help(Text("Commits ahead of and behind the upstream branch"))
            }
            Spacer(minLength: 4)
            if !changes.changes.isEmpty {
                ProjectChangeLineCountsLabel(added: changes.addedLineCount, removed: changes.removedLineCount)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: InterfaceScale.points(28))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("changes.summary")
    }

    private var branchTitle: Text {
        switch changes.branch {
        case .named(let name): Text(verbatim: name)
        case .detached(let commit): Text("Detached at \(commit)")
        case .unborn(let name): Text("\(name), no commits yet")
        }
    }

    private var upstreamDistance: String? {
        let parts = [
            changes.ahead.flatMap { $0 > 0 ? "↑\($0)" : nil },
            changes.behind.flatMap { $0 > 0 ? "↓\($0)" : nil },
        ]
        .compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }
}
