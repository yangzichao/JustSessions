import AppKit
import Carbon.HIToolbox
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct TerminalControlKeyTests {
    @Test func eachPressIsTheKeyItNames() {
        #expect(
            ControlKeyPress.all.map { TerminalControlKey($0.event(windowNumber: 0)) } == [
                .punctuationOrDigit("/"), .punctuationOrDigit("-"), .underscore, .punctuationOrDigit("7"), .punctuationOrDigit("2"),
                .punctuationOrDigit("="), .returnKey(withShift: false), .returnKey(withShift: true), .backspace(withShift: false),
                .bracketOrBackslash("["), .bracketOrBackslash("]"), .bracketOrBackslash("["), .bracketOrBackslash("\\"),
                .punctuationOrDigit("."), .underscore, nil,
            ])
    }

    @Test func keysEachEngineAlreadySendsRightAreLeftToIt() {
        #expect(TerminalControlKey(Self.key(kVK_Space, " ", modifiers: .control)) == nil)
        #expect(TerminalControlKey(Self.key(kVK_Tab, "\t", modifiers: .control)) == nil)
        #expect(TerminalControlKey(Self.key(kVK_ANSI_Slash, "/", modifiers: [.control, .option])) == nil)
        #expect(TerminalControlKey(Self.key(kVK_ANSI_Slash, "/", modifiers: [.control, .command])) == nil)
        #expect(TerminalControlKey(Self.key(kVK_ANSI_Slash, "/", modifiers: [])) == nil)
        #expect(TerminalControlKey(Self.key(kVK_ANSI_Semicolon, "ö", modifiers: .control)) == nil)
        #expect(TerminalControlKey(Self.key(kVK_ANSI_Grave, "§", modifiers: .control)) == nil)
    }

    @Test func keysAnEngineDropsOrSendsWithoutShiftAreTheirOwn() {
        let shift: NSEvent.ModifierFlags = [.control, .shift]
        #expect(TerminalControlKey(Self.key(kVK_ANSI_B, "B", modifiers: shift)) == .letterWithShift("b"))
        #expect(TerminalControlKey(Self.key(kVK_ANSI_I, "i", modifiers: .control)) == .letterTypingTabOrReturn("i"))
        #expect(TerminalControlKey(Self.key(kVK_ANSI_M, "m", modifiers: .control)) == .letterTypingTabOrReturn("m"))
        #expect(TerminalControlKey(Self.key(kVK_ANSI_Slash, "?", modifiers: shift)) == .punctuationOrDigit("?"))
        #expect(TerminalControlKey(Self.key(kVK_ANSI_2, "@", modifiers: shift)) == .punctuationOrDigit("@"))
        #expect(TerminalControlKey(Self.key(kVK_Delete, "\u{7f}", modifiers: shift)) == .backspace(withShift: true))
        #expect(TerminalControlKey(Self.key(kVK_Space, " ", modifiers: shift)) == .spaceWithShift)
    }

    @Test(arguments: TerminalEngine.allCases)
    func aTerminalWithoutTmuxSendsControlShiftLettersAsControlLetters(_ engine: TerminalEngine) async throws {
        let fixture = try KeyRecordingTerminalFixture(engine: engine)
        defer { fixture.tearDown() }
        try await fixture.start()

        for (keyCode, typed, modifiers) in [
            (kVK_ANSI_I, "i", .control), (kVK_ANSI_M, "m", .control), (kVK_ANSI_C, "C", [.control, .shift]),
        ] as [(Int, String, NSEvent.ModifierFlags)] {
            let press = Self.key(keyCode, typed, modifiers: modifiers)
            if !fixture.terminalView.performKeyEquivalent(with: press) { fixture.terminalView.keyDown(with: press) }
        }

        try await expectEventually { fixture.receivedInput.utf8.count >= 3 }
        #expect(fixture.receivedInput == "\t\r\u{03}", "Received:\(ControlKeyPress.readable(fixture.receivedInput))")
    }

    @Test func aKeyIsCSIuForThisMacsTmuxAndItsLegacyByteWithout() {
        let slash = TerminalControlKey.punctuationOrDigit("/")
        #expect(slash.bytesForTmux == "\u{1b}[47;5u")
        #expect(slash.legacyBytes == "\u{1f}")
        #expect(TerminalControlKey.punctuationOrDigit("=").legacyBytes == nil)
        #expect(TerminalControlKey.bracketOrBackslash("]").bytesForTmux == "\u{1d}")
        #expect(TerminalControlKey.returnKey(withShift: true).bytesForTmux == "\u{1b}[13;6u")
        #expect(TerminalControlKey.returnKey(withShift: true).legacyBytes == nil)
        #expect(TerminalControlKey.backspace(withShift: false).bytesForTmux == "\u{1b}[127;5u")
    }

    @Test func aSwiftTermTerminalWithoutTmuxSendsTheLegacyBytes() async throws {
        let fixture = try KeyRecordingTerminalFixture(engine: .swiftTerm)
        defer { fixture.tearDown() }
        try await fixture.start()
        let presses = ControlKeyPress.all.filter { $0.bytesWithoutTmux != nil }

        for press in presses {
            press.press(in: fixture.terminalView, windowNumber: fixture.window.windowNumber)
        }

        let expected = presses.compactMap(\.bytesWithoutTmux).joined()
        try await expectEventually { fixture.receivedInput.utf8.count >= expected.utf8.count }
        #expect(
            fixture.receivedInput == expected,
            "Received:\(ControlKeyPress.readable(fixture.receivedInput))\nExpected:\(ControlKeyPress.readable(expected))"
        )
    }

    /// AppKit offers a key with Control to every view in the window, so a split pane without the keyboard leaves it.
    @Test(arguments: TerminalEngine.allCases)
    func aTerminalWithoutTheKeyboardLeavesTheKeys(_ engine: TerminalEngine) async throws {
        let fixture = try KeyRecordingTerminalFixture(engine: engine)
        defer { fixture.tearDown() }
        fixture.terminalView.cliRunsInTmux = true
        try await fixture.start()
        fixture.window.makeFirstResponder(nil)

        for press in [ControlKeyPress.slash, .returnKey, .backspace] {
            #expect(!fixture.terminalView.performKeyEquivalent(with: press.event(windowNumber: fixture.window.windowNumber)))
        }

        try await Task.sleep(for: .milliseconds(200))
        #expect(fixture.receivedInput.isEmpty)
    }

    @Test func whileAnInputMethodComposesTextASwiftTermTerminalLeavesTheKeysToIt() throws {
        let fixture = try KeyRecordingTerminalFixture(engine: .swiftTerm)
        defer { fixture.tearDown() }
        let terminalView = try #require(fixture.terminalView as? SelectableTerminalView)
        terminalView.cliRunsInTmux = true
        terminalView.setMarkedText(
            "ni", selectedRange: NSRange(location: 2, length: 0), replacementRange: NSRange(location: NSNotFound, length: 0)
        )

        #expect(terminalView.bytesToSend(forControlKey: ControlKeyPress.slash.event(windowNumber: 0)) != nil)
        #expect(!terminalView.performKeyEquivalent(with: ControlKeyPress.slash.event(windowNumber: fixture.window.windowNumber)))
    }

    @Test func aGhosttyTerminalSendsControlKeysItselfOnlyInTmux() async throws {
        let fixture = try KeyRecordingTerminalFixture(engine: .ghostty)
        defer { fixture.tearDown() }
        let terminalView = try #require(fixture.terminalView as? GhosttyTabTerminalView)
        try await fixture.start()
        let slash = ControlKeyPress.slash.event(windowNumber: fixture.window.windowNumber)

        #expect(!terminalView.sendControlKey(slash))
        terminalView.cliRunsInTmux = true
        #expect(terminalView.sendControlKey(slash))

        try await expectEventually { !fixture.receivedInput.isEmpty }
        #expect(fixture.receivedInput == "\u{1b}[47;5u")
    }

    private static func key(_ keyCode: Int, _ charactersIgnoringModifiers: String, modifiers: NSEvent.ModifierFlags) -> NSEvent {
        NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: modifiers,
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            characters: charactersIgnoringModifiers,
            charactersIgnoringModifiers: charactersIgnoringModifiers,
            isARepeat: false,
            keyCode: UInt16(keyCode)
        )!
    }
}
