import AppKit
import Testing

@testable import JustSessions

/// AppKit offers a key with Control to `performKeyEquivalent` before `keyDown`, but only to `keyDown` while the app is
/// in the background.
@MainActor
struct ControlKeyDeliveryTests {
    @Test(arguments: TerminalEngine.allCases)
    func keysWithControlArriveTheSameInTheBackground(_ engine: TerminalEngine) async throws {
        let keysWithControl = KeyCombination.all.filter { $0.modifiers.contains(.control) }
        let whileActive = try await received(engine, pressing: keysWithControl) { $0.press(in: $1, windowNumber: $2) }
        let inTheBackground = try await received(engine, pressing: keysWithControl) { $0.pressInTheBackground(in: $1, windowNumber: $2) }

        #expect(whileActive.count == keysWithControl.count)
        for (index, key) in keysWithControl.enumerated() where whileActive[index] != inTheBackground[index] {
            Issue.record("\(key): \(ControlKeyPress.readable(inTheBackground[index])) in the background")
        }
    }

    private func received(
        _ engine: TerminalEngine, pressing keys: [KeyCombination], with press: (KeyCombination, NSView, Int) -> Void
    ) async throws -> [String] {
        let fixture = try KeyRecordingTerminalFixture(engine: engine)
        defer { fixture.tearDown() }
        fixture.terminalView.cliRunsInTmux = true
        try await fixture.start()

        for key in keys {
            press(key, fixture.terminalView, fixture.window.windowNumber)
            fixture.terminalView.sendThroughItsEngine(Self.endOfKey)
        }

        try await expectEventually { fixture.receivedInput.components(separatedBy: Self.endOfKey).count > keys.count }
        return Array(fixture.receivedInput.components(separatedBy: Self.endOfKey).prefix(keys.count))
    }

    private static let endOfKey = "{end}"
}
