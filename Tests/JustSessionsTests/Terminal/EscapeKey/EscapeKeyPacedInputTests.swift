import AppKit
import Carbon.HIToolbox
import Testing

@testable import JustSessions

@MainActor
struct EscapeKeyPacedInputTests {
    private static let escape = EscapeKeyBytes.typed
    private static let mouseMovement = Array("\u{1B}[<35;61;29M".utf8)
    private static let focusLoss = Array("\u{1B}[O".utf8)
    private static let click = Array("\u{1B}[<0;61;29M".utf8)
    private static let letter = Array("a".utf8)

    @Test func whatFollowsAnEscWaitsForThePauseAndKeepsItsOrder() {
        let recorder = Recorder()

        recorder.input.send(Self.escape)
        recorder.input.send(Self.click)
        recorder.input.send(Self.focusLoss)
        #expect(recorder.written == [Self.escape])

        recorder.endPause()
        #expect(recorder.written == [Self.escape, Self.click, Self.focusLoss])
        #expect(!recorder.isPaused)
    }

    @Test func aSecondEscWaitsAndThenPausesAgain() {
        let recorder = Recorder()

        recorder.input.send(Self.escape)
        recorder.input.send(Self.escape)
        recorder.input.send(Self.letter)
        #expect(recorder.written == [Self.escape])

        recorder.endPause()
        #expect(recorder.written == [Self.escape, Self.escape])

        recorder.endPause()
        #expect(recorder.written == [Self.escape, Self.escape, Self.letter])
    }

    @Test func theMouseMovingIsNotReportedUntilAWhileAfterTheLastEsc() {
        let recorder = Recorder()

        recorder.input.send(Self.escape)
        recorder.input.send(Self.mouseMovement)
        recorder.endPause()
        recorder.input.send(Self.mouseMovement + Self.mouseMovement)
        recorder.input.send(Self.escape)
        recorder.endPause()
        recorder.endTimeWithoutMouseMovement()
        recorder.input.send(Self.mouseMovement)
        #expect(recorder.written == [Self.escape, Self.escape])

        recorder.endTimeWithoutMouseMovement()
        recorder.input.send(Self.mouseMovement)
        #expect(recorder.written == [Self.escape, Self.escape, Self.mouseMovement])
    }

    @Test func everyEscPressedReachesTheProgramHoweverFastTheyCome() {
        let recorder = Recorder()

        for _ in 0..<4 { recorder.input.send(Self.escape) }
        for _ in 0..<4 { recorder.endPause() }

        #expect(recorder.written == Array(repeating: Self.escape, count: 4))
        #expect(!recorder.isPaused)
    }

    @Test func aHeldEscKeyRepeatsNoFasterThanThePause() {
        let recorder = Recorder()
        let repeated = Self.keyEvent(kVK_Escape, "\u{1B}", isARepeat: true)
        #expect(!recorder.input.isHeldEscapeRepeatingDuringThePause(repeated))

        recorder.input.send(Self.escape)
        #expect(recorder.input.isHeldEscapeRepeatingDuringThePause(repeated))
        #expect(!recorder.input.isHeldEscapeRepeatingDuringThePause(Self.keyEvent(kVK_Escape, "\u{1B}", isARepeat: false)))
        #expect(!recorder.input.isHeldEscapeRepeatingDuringThePause(Self.keyEvent(kVK_ANSI_A, "a", isARepeat: true)))

        recorder.endPause()
        #expect(!recorder.input.isHeldEscapeRepeatingDuringThePause(repeated))
    }

    @Test func otherInputGoesOutAtOnce() {
        let recorder = Recorder()
        let inputs = [Array("a".utf8), Array("\u{1B}b".utf8), Array("\u{1B}[A".utf8), Self.mouseMovement]

        inputs.forEach(recorder.input.send)

        #expect(recorder.written == inputs)
        #expect(!recorder.isPaused)
    }

    @Test func onlyTheEscKeyTakesTheBytesSetForIt() {
        let recorder = Recorder()
        recorder.input.escapeBytes = EscapeKeyBytes.readByTmuxWhateverFollows

        recorder.input.send(Self.focusLoss)
        recorder.input.send(Self.escape)
        recorder.endPause()

        #expect(recorder.written == [Self.focusLoss, Array("\u{1B}[27;1;27~".utf8)])
    }

    @Test(arguments: TerminalEngine.allCases)
    func onlyThisMacsTmuxGetsTheEncodedEscBeforeAHostAnnouncesItsTmux(_ engine: TerminalEngine) {
        func input(host: SessionHost, provider: ConversationProvider?, tmuxSessionName: String?) -> EscapeKeyPacedInput {
            TerminalSession(
                engine: engine,
                conversation: nil,
                provider: provider,
                projectPath: "/tmp",
                action: .new,
                displayTitle: "Tab",
                command: NativeCLICommand(executablePath: "/bin/sh", arguments: [], workingDirectory: "/tmp", environment: []),
                host: host,
                tmuxSessionName: tmuxSessionName
            ).terminalView.processInput
        }

        let forTmux = EscapeKeyBytes.readByTmuxWhateverFollows
        #expect(input(host: .thisMac, provider: .claude, tmuxSessionName: "justsessions-claude-abc").escapeBytes == forTmux)
        #expect(input(host: .thisMac, provider: nil, tmuxSessionName: "justsessions-terminal-abc").escapeBytes == forTmux)
        #expect(input(host: .thisMac, provider: .claude, tmuxSessionName: nil).escapeBytes == Self.escape)

        let tabInHostsTmux = input(host: .ssh("devbox"), provider: .claude, tmuxSessionName: "justsessions-claude-abc")
        #expect(tabInHostsTmux.escapeBytes == Self.escape)
        #expect(tabInHostsTmux.hostTmuxAnnouncement != nil)
        let tabWithoutTmux = input(host: .ssh("devbox"), provider: .claude, tmuxSessionName: nil)
        #expect(tabWithoutTmux.escapeBytes == Self.escape)
        #expect(tabWithoutTmux.hostTmuxAnnouncement == nil)
    }

    private static func keyEvent(_ keyCode: Int, _ characters: String, isARepeat: Bool) -> NSEvent {
        NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: [],
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            characters: characters,
            charactersIgnoringModifiers: characters,
            isARepeat: isARepeat,
            keyCode: UInt16(keyCode)
        )!
    }

    @MainActor
    private final class Recorder {
        private(set) var written: [[UInt8]] = []
        private var pauseEnd: (@MainActor () -> Void)?
        private var endsOfTimeWithoutMouseMovement: [@MainActor () -> Void] = []
        private(set) lazy var input = EscapeKeyPacedInput(
            runAfter: { [weak self] delay, action in
                switch delay {
                case EscapeKeyPacedInput.pauseAfterEscape: self?.pauseEnd = action
                default: self?.endsOfTimeWithoutMouseMovement.append(action)
                }
            },
            write: { [weak self] bytes in self?.written.append(bytes) }
        )

        var isPaused: Bool { pauseEnd != nil }

        func endTimeWithoutMouseMovement() { endsOfTimeWithoutMouseMovement.removeFirst()() }

        func endPause() {
            let action = pauseEnd
            pauseEnd = nil
            action?()
        }
    }
}
