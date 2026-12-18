import AppKit
import Carbon.HIToolbox

@testable import JustSessions

/// Esc pressed with a focus report, a mouse movement, another Esc, or a letter right behind it, and what a CLI that asks
/// for neither focus nor mouse reports receives.
@MainActor
enum EscapeKeyWithInputRightBehind {
    static let bytesTheCLIReceives = "\u{1B}" + "\u{1B}" + "\u{1B}\u{1B}" + "\u{1B}a"

    static func press(in tab: TerminalSession, windowNumber: Int) async throws {
        let view = tab.terminalView
        let pressEscape = { view.keyDown(with: key(kVK_Escape, "\u{1B}", windowNumber: windowNumber)) }
        let inputsRightBehind: [() -> Void] = [
            { view.sendThroughItsEngine("\u{1B}[O") },
            { view.sendThroughItsEngine("\u{1B}[<35;61;29M") },
            pressEscape,
            { view.keyDown(with: key(kVK_ANSI_A, "a", windowNumber: windowNumber)) },
        ]
        for sendInputRightBehind in inputsRightBehind {
            pressEscape()
            sendInputRightBehind()
            try await Task.sleep(for: .milliseconds(400))
        }
    }

    private static func key(_ keyCode: Int, _ characters: String, windowNumber: Int) -> NSEvent {
        NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: windowNumber,
            context: nil,
            characters: characters,
            charactersIgnoringModifiers: characters,
            isARepeat: false,
            keyCode: UInt16(keyCode)
        )!
    }
}
