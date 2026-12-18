import AppKit
import Carbon.HIToolbox
import Testing

@testable import JustSessions

@MainActor
struct TerminalOptionKeyTests {
    @Test func withPinyinsFullWidthPunctuationTheKeysUSCharacterCounts() {
        #expect(Self.bytes(kVK_ANSI_Period, "。", .option) == "\u{1B}.")
        #expect(Self.bytes(kVK_ANSI_Comma, "，", .option) == "\u{1B},")
        #expect(Self.bytes(kVK_ANSI_Comma, "《", [.option, .shift]) == "\u{1B}<")
        #expect(Self.bytes(kVK_ANSI_RightBracket, "】", [.control, .option]) == "\u{1B}[93;7u")
    }

    @Test func inTmuxALetterWithShiftKeepsItsShift() {
        #expect(Self.bytes(kVK_ANSI_Z, "Z", [.option, .shift]) == "\u{1B}[90;4u")
        #expect(Self.bytes(kVK_ANSI_Z, "Z", [.option, .shift], cliRunsInTmux: false) == "\u{1B}Z")
    }

    @Test func anotherLayoutsLetterIsTheLetterItTypes() {
        #expect(Self.bytes(kVK_ANSI_Semicolon, "ö", .option) == "\u{1B}ö")
    }

    @Test func withoutTmuxControlWithOptionIsEscAndTheControlByte() {
        #expect(Self.bytes(kVK_ANSI_B, "b", [.control, .option], cliRunsInTmux: false) == "\u{1B}\u{02}")
        #expect(Self.bytes(kVK_ANSI_I, "i", [.control, .option], cliRunsInTmux: false) == "\u{1B}\t")
        #expect(Self.bytes(kVK_ANSI_LeftBracket, "[", .option, cliRunsInTmux: false) == "\u{1B}[")
        #expect(Self.bytes(kVK_Return, "\r", [.option, .shift], cliRunsInTmux: false) == "\u{1B}\r")
    }

    @Test func keysWithCommandAndKeysThatTypeNothingAreLeftToTheEngine() {
        #expect(Self.bytes(kVK_ANSI_B, "b", [.option, .command]) == nil)
        #expect(Self.bytes(kVK_ANSI_B, "b", []) == nil)
        #expect(Self.bytes(kVK_F5, String(UnicodeScalar(UInt32(NSF5FunctionKey))!), .option) == nil)
        #expect(Self.bytes(kVK_UpArrow, String(UnicodeScalar(UInt32(NSUpArrowFunctionKey))!), .option) == nil)
    }

    /// Off, Option types what the layout gives it.
    @Test func whileOptionIsNotMetaItsKeysAreLeftToTheEngine() {
        let press = Self.event(kVK_ANSI_B, "b", .option)
        #expect(TerminalKeyBytes.bytes(for: press, cliRunsInTmux: true, optionIsMeta: true) == "\u{1B}b")
        #expect(TerminalKeyBytes.bytes(for: press, cliRunsInTmux: true, optionIsMeta: false) == nil)
    }

    /// Esc on its own would wait for the pause after it, and read as the Esc key.
    @Test(arguments: TerminalEngine.allCases)
    func eachKeyWithOptionGoesOutInOneWrite(_ engine: TerminalEngine) async throws {
        let fixture = try KeyRecordingTerminalFixture(engine: engine)
        defer { fixture.tearDown() }
        try await fixture.start()

        for (keyCode, typed) in [(kVK_ANSI_B, "b"), (kVK_Delete, "\u{7F}"), (kVK_Return, "\r")] {
            fixture.terminalView.keyDown(with: Self.event(keyCode, typed, .option))
        }
        fixture.terminalView.processInput.send(Array("end".utf8))

        let expected = "\u{1B}b\u{1B}\u{7F}\u{1B}\r"
        try await expectEventually { fixture.receivedInput.utf8.count >= expected.utf8.count + 3 }
        #expect(
            fixture.receivedInput.replacingOccurrences(of: "end", with: "") == expected,
            "Received:\(ControlKeyPress.readable(fixture.receivedInput))")
        #expect(engine == .ghostty || fixture.receivedInput == expected + "end")
    }

    private static func bytes(
        _ keyCode: Int, _ typed: String, _ modifiers: NSEvent.ModifierFlags, cliRunsInTmux: Bool = true
    ) -> String? {
        TerminalOptionKey(event(keyCode, typed, modifiers))?.bytes(cliRunsInTmux: cliRunsInTmux)
    }

    private static func event(_ keyCode: Int, _ typed: String, _ modifiers: NSEvent.ModifierFlags) -> NSEvent {
        NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: modifiers,
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            characters: typed,
            charactersIgnoringModifiers: typed,
            isARepeat: false,
            keyCode: UInt16(keyCode)
        )!
    }
}
