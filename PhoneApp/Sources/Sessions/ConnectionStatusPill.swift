import SwiftUI

struct ConnectionStatusPill: View {
    let state: MacConnectionState

    var body: some View {
        HStack(spacing: 6) {
            if state == .connecting {
                ProgressView().controlSize(.mini)
            } else {
                Circle().fill(dotColor).frame(width: 7, height: 7)
            }
            Text(label)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(dotColor.opacity(0.14), in: .capsule)
        .foregroundStyle(ThemePalette.ink)
        .fixedSize()
        .accessibilityElement(children: .combine)
    }

    private var label: LocalizedStringKey {
        switch state {
        case .connecting: "Connecting"
        case .connected(let route): route.displayName
        case .unreachable: "Offline"
        case .notTrusted: "Not paired"
        }
    }

    private var dotColor: ThemeColor {
        switch state {
        case .connecting: ThemePalette.secondaryText
        case .connected: ThemePalette.live
        case .unreachable: ThemePalette.warning
        case .notTrusted: ThemePalette.error
        }
    }
}

extension ConnectionRoute {
    var displayName: LocalizedStringKey {
        switch self {
        case .localNetwork: "Wi-Fi"
        case .tailscale: "Tailscale"
        case .otherHost(let host): "\(host)"
        }
    }
}

struct ConnectionStatusToolbarItem: ToolbarContent {
    let state: MacConnectionState

    var body: some ToolbarContent {
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: .topBarLeading) {
                ConnectionStatusPill(state: state)
            }
            .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .topBarLeading) {
                ConnectionStatusPill(state: state)
            }
        }
    }
}
