import SwiftUI

struct SessionStatusIndicator: View {
    let status: SessionRunStatus
    var description: String?
    @Environment(\.locale) private var locale

    static func descriptionOfDetachedCLI(_ status: SessionRunStatus, on host: SessionHost, in locale: Locale) -> String {
        AppLocalization.string(
            "\(status.summary(in: locale)) · in tmux on \(host.nameInSentence(in: locale)), no tab open; click to reattach", in: locale)
    }

    var body: some View {
        let description = description ?? status.summary(in: locale)
        glyph
            .frame(width: InterfaceScale.points(10), height: InterfaceScale.points(10))
            .help(description)
            .accessibilityElement()
            .accessibilityLabel(description)
    }

    @ViewBuilder
    private var glyph: some View {
        switch status {
        case .running(.working):
            WorkingSpinner()
        case .running(.needsInput):
            Image(systemName: "exclamationmark.circle.fill")
                .font(ThemeFont.glyph(.control, weight: .semibold))
                .foregroundStyle(ThemePalette.warning)
        case .finishedUnseen:
            Image(systemName: "circle.fill")
                .font(ThemeFont.glyph(.statusMark, weight: .semibold))
                .foregroundStyle(ThemePalette.unseenTurn)
        case .running(.idle), .running(nil):
            Image(systemName: "circle.fill")
                .font(ThemeFont.glyph(.statusDot, weight: .semibold))
                .foregroundStyle(ThemePalette.live)
        case .ended:
            Image(systemName: "circle")
                .font(ThemeFont.glyph(.statusDot, weight: .semibold))
                .foregroundStyle(ThemePalette.secondaryText)
        case .waitingToBeShown:
            Image(systemName: "circle.dotted")
                .font(ThemeFont.glyph(.statusMark, weight: .semibold))
                .foregroundStyle(ThemePalette.secondaryText)
        }
    }
}
