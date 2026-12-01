import AVKit
import SwiftUI

struct ProjectFileMediaPreview: View {
    let fileURL: URL
    let isAudioOnly: Bool

    var body: some View {
        if isAudioOnly {
            VStack(spacing: 16) {
                Spacer(minLength: 0)
                Image(systemName: "waveform")
                    .font(ThemeFont.glyph(.emptyState, weight: .light))
                    .foregroundStyle(ThemePalette.secondaryText)
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                ProjectFilePlayerView(fileURL: fileURL)
                    .frame(height: 40)
                    .clipShape(RoundedRectangle(.card))
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
            }
        } else {
            ProjectFilePlayerView(fileURL: fileURL)
        }
    }
}

private struct ProjectFilePlayerView: NSViewRepresentable {
    let fileURL: URL

    func makeNSView(context: Context) -> AVPlayerView {
        let playerView = AVPlayerView()
        playerView.controlsStyle = .inline
        playerView.showsFullScreenToggleButton = true
        playerView.videoGravity = .resizeAspect
        playerView.setAccessibilityIdentifier("filePreview.player")
        playerView.player = AVPlayer(url: fileURL)
        return playerView
    }

    func updateNSView(_ playerView: AVPlayerView, context: Context) {}

    static func dismantleNSView(_ playerView: AVPlayerView, coordinator: ()) {
        playerView.player?.pause()
        playerView.player = nil
    }
}
