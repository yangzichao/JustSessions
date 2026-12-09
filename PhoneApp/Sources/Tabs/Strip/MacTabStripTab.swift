import JustSessionsPhoneProtocol
import SwiftUI

struct MacTabStripTab: View {
    static let minimumWidth: CGFloat = 100
    static let maximumWidth: CGFloat = 200

    let tab: PhoneTab
    let availability: MacTabAvailability
    let color: ThemeColor
    let isOpen: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                MacTabIcon(toolName: tab.toolName)
                Text(tab.title)
                    .font(.footnote)
                    .foregroundStyle(ThemePalette.ink)
                    .lineLimit(1)
                Spacer(minLength: 2)
                SessionStatusMark(status: tab.status)
            }
            .padding(.horizontal, 10)
            .frame(minWidth: Self.minimumWidth, maxWidth: Self.maximumWidth, minHeight: 32, maxHeight: 32)
            .opacity(availability.sessionID == nil ? 0.5 : 1)
            .background {
                if isOpen {
                    UnevenRoundedRectangle(topLeadingRadius: 8, topTrailingRadius: 8, style: .continuous)
                        .fill(ThemePalette.contentSurface)
                        .overlay {
                            UnevenRoundedRectangle(topLeadingRadius: 8, topTrailingRadius: 8, style: .continuous)
                                .strokeBorder(color, lineWidth: 2)
                        }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOpen ? .isSelected : [])
        .accessibilityHint(availability.shortReason ?? Text(verbatim: ""))
    }
}
