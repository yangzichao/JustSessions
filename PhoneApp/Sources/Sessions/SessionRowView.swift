import JustSessionsPhoneProtocol
import SwiftUI

struct SessionRowView: View {
    let session: PhoneSessionSummary

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ProviderBadgeView(toolName: session.toolName)
            VStack(alignment: .leading, spacing: 3) {
                Text(session.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(ThemePalette.ink)
                    .lineLimit(2)
                Text("\(session.projectName) · \(session.toolName)")
                    .font(.subheadline)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .lineLimit(1)
                if let wait = session.wait {
                    SessionWaitLine(wait: wait)
                        .padding(.top, 2)
                }
            }
            Spacer(minLength: 4)
            if session.wait == nil {
                SessionStatusLabel(status: session.status)
                    .padding(.top, 2)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

struct SessionWaitLine: View {
    let wait: PhoneSessionWait

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            HStack(spacing: 5) {
                Image(systemName: "bell.badge.fill")
                    .symbolRenderingMode(.hierarchical)
                Text(wait.reason)
                    .lineLimit(1)
                Text("·")
                Text(RelativeWaitDuration.text(since: wait.since, now: context.date))
                    .monospacedDigit()
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(ThemePalette.warningText)
        }
    }
}

struct SessionStatusLabel: View {
    let status: PhoneSessionStatus

    var body: some View {
        switch status {
        case .working:
            HStack(spacing: 5) {
                Circle().fill(ThemePalette.live).frame(width: 7, height: 7)
                    .symbolEffect(.pulse)
                Text("Working")
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(ThemePalette.secondaryText)
        case .idle:
            Text("Idle")
                .font(.caption.weight(.medium))
                .foregroundStyle(ThemePalette.tertiaryText)
        case .waiting:
            EmptyView()
        }
    }
}

enum RelativeWaitDuration {
    static func text(since: Date, now: Date) -> String {
        let seconds = max(0, now.timeIntervalSince(since))
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 1
        formatter.allowedUnits = seconds < 60 ? [.second] : seconds < 3600 ? [.minute] : seconds < 86400 ? [.hour] : [.day]
        return formatter.string(from: seconds) ?? ""
    }
}
