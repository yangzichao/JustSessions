import SwiftUI

struct TerminalTabHoverCard: View {
    @ObservedObject var session: TerminalSession
    let projectDisplayName: String
    let hostDisplayName: String?
    @Environment(\.locale) private var locale

    var body: some View {
        TabHoverCardSurface {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: session.displayTitle)
                    .font(ThemeFont.heading)
                    .foregroundStyle(ThemePalette.ink)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: location)
                    .font(ThemeFont.detail)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .lineLimit(1)
                    .truncationMode(.middle)
                ThemeDivider()
                    .padding(.vertical, 4)
                HStack(spacing: 6) {
                    SessionStatusIndicator(status: session.runStatus)
                    Text(verbatim: session.runStatus.summary(in: locale))
                        .lineLimit(1)
                }
                .font(ThemeFont.detail)
                .foregroundStyle(ThemePalette.secondaryText)
            }
        }
    }

    private var location: String {
        [
            projectDisplayName, hostDisplayName, session.provider?.rawValue ?? AppLocalization.string("Terminal", in: locale),
            session.conversation?.model?.label,
        ]
        .compactMap { $0 }
        .joined(separator: " · ")
    }
}
