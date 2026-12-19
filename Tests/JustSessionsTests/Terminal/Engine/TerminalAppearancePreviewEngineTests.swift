import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct TerminalAppearancePreviewEngineTests {
    @Test func choosingAnotherEngineRedrawsThePreviewWithIt() async throws {
        _ = NSApplication.shared
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let engineStore = TerminalEngineStore(userDefaults: settings.userDefaults)
        let hostingView = NSHostingView(
            rootView: ScrollView {
                TerminalSettingsView(
                    appearanceStore: TerminalAppearanceStore(userDefaults: settings.userDefaults),
                    engineStore: engineStore,
                    optionKeyStore: TerminalOptionKeyStore(userDefaults: settings.userDefaults),
                    copyOnSelectStore: TerminalCopyOnSelectStore(userDefaults: settings.userDefaults),
                    themeStore: AppThemeStore(userDefaults: settings.userDefaults)
                )
            })
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 700, height: 600), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
        defer { window.close() }

        func previewEngines() -> [TerminalEngine] {
            hostingView.layoutSubtreeIfNeeded()
            return terminalEngines(in: hostingView)
        }

        try await expectEventually { previewEngines() == [.swiftTerm] }

        engineStore.setEngine(.ghostty)

        try await expectEventually { previewEngines() == [.ghostty] }
    }

    private func terminalEngines(in view: NSView) -> [TerminalEngine] {
        let engines: [TerminalEngine] =
            switch view {
            case is GhosttyTabTerminalView: [.ghostty]
            case is SelectableTerminalView: [.swiftTerm]
            default: []
            }
        return engines + view.subviews.flatMap(terminalEngines(in:))
    }
}
