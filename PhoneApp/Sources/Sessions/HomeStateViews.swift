import SwiftUI

struct ConnectingView: View {
    let macName: String

    var body: some View {
        VStack(spacing: 14) {
            ProgressView().controlSize(.large)
            Text("Connecting to \(macName)…")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}

struct NoSessionsView: View {
    let macName: String

    var body: some View {
        ScrollView {
            ContentUnavailableView {
                Label("No CLIs are running on \(macName)", systemImage: "terminal")
            } description: {
                Text("Start a session in JustSessions on your Mac and it shows up here.")
            }
            .padding(.top, 120)
        }
        .background(Color(.systemGroupedBackground))
    }
}

struct NotTrustedView: View {
    let macName: String
    let onPairAgain: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Not trusted any more", systemImage: "lock.trianglebadge.exclamationmark")
        } description: {
            Text("\(macName) removed this \(ThisDevice.model), or was reset. Pair again to keep using it.")
        } actions: {
            Button("Pair Again", action: onPairAgain)
                .buttonStyle(.borderedProminent)
        }
        .background(Color(.systemGroupedBackground))
    }
}

struct UnreachableCard: View {
    let macName: String
    let onRetry: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label {
                Text("Can't reach \(macName)")
                    .font(.headline)
            } icon: {
                Image(systemName: "wifi.exclamationmark")
                    .foregroundStyle(.orange)
            }
            VStack(alignment: .leading, spacing: 8) {
                UnreachableChecklistItem(text: "This \(ThisDevice.model) is on the Mac's Wi-Fi, or Tailscale or your VPN is on")
                UnreachableChecklistItem(text: "The Mac is awake")
                UnreachableChecklistItem(text: "JustSessions is open with Phone access on")
                UnreachableChecklistItem(text: "JustSessions may use the local network")
            }
            HStack {
                Button("Try Again", action: onRetry)
                    .buttonStyle(.borderedProminent)
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(.bordered)
            }
            .controlSize(.small)
            .padding(.top, 2)
        }
        .padding(.vertical, 6)
    }
}

struct UnreachableChecklistItem: View {
    let text: LocalizedStringKey

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "circle")
                .font(.system(size: 7, weight: .bold))
                .foregroundStyle(.secondary)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
