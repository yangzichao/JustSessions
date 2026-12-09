import JustSessionsPhoneProtocol
import SwiftUI

struct SessionInputPanel: View {
    let mode: SessionDetailMode
    let hasEnded: Bool
    let canType: Bool
    let isConnected: Bool
    let onSendText: (String) -> Bool
    let onSendKey: (PhoneQuickKey) -> Bool

    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(ThemePalette.hairline).frame(height: 1)
            Group {
                if hasEnded {
                    SessionPanelNote(systemImage: "stop.circle", text: "This session has ended. Its chat stays readable.")
                } else if !canType {
                    SessionPanelNote(systemImage: "eye", text: "This phone can only view. Change it on your Mac.")
                } else {
                    VStack(spacing: 8) {
                        QuickKeysBar(onKey: { key in _ = onSendKey(key) })
                        if mode == .chat {
                            ComposeBar(isEnabled: isConnected, onSend: onSendText)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
        }
        .background(ThemePalette.sidebarSurface)
    }
}

struct SessionPanelNote: View {
    let systemImage: String
    let text: LocalizedStringKey

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.footnote)
            .foregroundStyle(ThemePalette.secondaryText)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
    }
}
