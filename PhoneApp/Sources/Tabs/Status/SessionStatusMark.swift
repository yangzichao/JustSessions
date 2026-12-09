import JustSessionsPhoneProtocol
import SwiftUI

struct SessionStatusMark: View {
    let status: PhoneTabStatus

    var body: some View {
        glyph
            .frame(width: 16, height: 16)
            .accessibilityElement()
            .accessibilityLabel(status.summary)
    }

    @ViewBuilder
    private var glyph: some View {
        switch status {
        case .working:
            WorkingSpinner()
        case .waiting:
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(ThemePalette.warning)
        case .finishedUnseen:
            Image(systemName: "circle.fill")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(ThemePalette.unseenTurn)
        case .idle:
            Image(systemName: "circle.fill")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(ThemePalette.live)
        case .ended:
            Image(systemName: "circle")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(ThemePalette.secondaryText)
        case .notStarted:
            Image(systemName: "circle.dotted")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(ThemePalette.secondaryText)
        }
    }
}

extension PhoneTabStatus {
    init(_ sessionStatus: PhoneSessionStatus) {
        switch sessionStatus {
        case .working: self = .working
        case .waiting: self = .waiting
        case .idle: self = .idle
        }
    }

    var summary: LocalizedStringKey {
        switch self {
        case .working: "Working"
        case .waiting: "Needs your input"
        case .finishedUnseen: "Finished its turn, not seen yet"
        case .idle: "Idle"
        case .ended: "Ended"
        case .notStarted: "Not started"
        }
    }

    static func mostPressing(of statuses: [PhoneTabStatus]) -> PhoneTabStatus? {
        [.waiting, .finishedUnseen, .working, .idle].first(where: statuses.contains)
    }
}
