import JustSessionsPhoneProtocol
import SwiftUI

struct QuickKeysBar: View {
    let onKey: (PhoneQuickKey) -> Void
    @State private var tapCount = 0

    var body: some View {
        ViewThatFits(in: .horizontal) {
            keyRow(fillsWidth: true)
                .padding(.horizontal, 12)
            ScrollView(.horizontal, showsIndicators: false) {
                keyRow(fillsWidth: false)
                    .padding(.horizontal, 12)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: tapCount)
    }

    private func keyRow(fillsWidth: Bool) -> some View {
        HStack(spacing: 6) {
            ForEach(PhoneQuickKey.allCases, id: \.self) { key in
                Button {
                    tapCount += 1
                    onKey(key)
                } label: {
                    Text(key.label)
                        .font(.system(.subheadline, design: .monospaced).weight(.semibold))
                        .lineLimit(1)
                        .fixedSize()
                        .frame(minWidth: 40, maxWidth: fillsWidth ? .infinity : nil, minHeight: 36)
                        .padding(.horizontal, fillsWidth ? 0 : 6)
                        .foregroundStyle(ThemePalette.ink)
                        .background(ThemePalette.raisedSurface, in: RoundedRectangle(.control))
                        .overlay(RoundedRectangle(.control).stroke(ThemePalette.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(key.accessibilityName)
            }
        }
    }
}

extension PhoneQuickKey {
    var accessibilityName: LocalizedStringKey {
        switch self {
        case .escape: "Escape"
        case .up: "Up arrow"
        case .down: "Down arrow"
        case .enter: "Return"
        case .tab: "Tab"
        case .backTab: "Shift-Tab"
        case .interrupt: "Control-C"
        }
    }
}
