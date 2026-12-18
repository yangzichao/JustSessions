import AppKit
import Carbon.HIToolbox

/// Every longer key starts with the Esc key's byte. tmux reads bytes that follow it within `escape-time` as part of one
/// key, and OpenCode and Pi do so with those that come in the same read, so a mouse movement, a focus report, or another
/// key right behind an Esc takes it away from the CLI.
@MainActor
final class EscapeKeyPacedInput {
    /// OpenCode 1.18.35 needs 30 ms, and Pi 1.1.0 and Codex 0.178 less. A busy host or connection shortens the gap they see.
    static let pauseAfterEscape = DispatchTimeInterval.milliseconds(100)
    /// The pointer moves on while Esc is pressed, so its reports are the likeliest to catch up with a late Esc, and each
    /// new one replaces the last.
    static let timeWithoutMouseMovementAfterEscape = DispatchTimeInterval.milliseconds(300)

    var escapeBytes = EscapeKeyBytes.typed
    var hostTmuxAnnouncement: HostTmuxEscapeKeyAnnouncement?

    private let write: @MainActor ([UInt8]) -> Void
    private let runAfter: @MainActor (DispatchTimeInterval, @escaping @MainActor () -> Void) -> Void
    private var isPausedAfterEscape = false
    private var recentEscapeCount = 0
    private var waitingInput: [[UInt8]] = []

    init(
        runAfter: @escaping @MainActor (DispatchTimeInterval, @escaping @MainActor () -> Void) -> Void = runOnMainQueue,
        write: @escaping @MainActor ([UInt8]) -> Void
    ) {
        self.runAfter = runAfter
        self.write = write
    }

    func send(_ input: [UInt8]) {
        if recentEscapeCount > 0, MouseMovementReport.isAll(of: input) { return }
        guard isPausedAfterEscape else {
            writeNow(input)
            return
        }
        waitingInput.append(input)
    }

    func outputArrived(_ output: ArraySlice<UInt8>) {
        guard hostTmuxAnnouncement != nil else { return }
        hostTmuxAnnouncement?.listen(to: output)
        if hostTmuxAnnouncement?.isHeard == true { escapeBytes = EscapeKeyBytes.readByTmuxWhateverFollows }
        if hostTmuxAnnouncement?.isStillListening == false { hostTmuxAnnouncement = nil }
    }

    /// A held Esc key can repeat faster than one pause, and the repeats would go on after its release.
    func isHeldEscapeRepeatingDuringThePause(_ event: NSEvent) -> Bool {
        isPausedAfterEscape && event.isARepeat && Int(event.keyCode) == kVK_Escape
    }

    private func writeNow(_ input: [UInt8]) {
        guard input == EscapeKeyBytes.typed else {
            write(input)
            return
        }
        write(escapeBytes)
        isPausedAfterEscape = true
        runAfter(Self.pauseAfterEscape) { [weak self] in self?.writeWaitingInput() }
        recentEscapeCount += 1
        runAfter(Self.timeWithoutMouseMovementAfterEscape) { [weak self] in self?.recentEscapeCount -= 1 }
    }

    private func writeWaitingInput() {
        isPausedAfterEscape = false
        while !isPausedAfterEscape, !waitingInput.isEmpty {
            writeNow(waitingInput.removeFirst())
        }
    }

    private static func runOnMainQueue(after delay: DispatchTimeInterval, _ action: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            MainActor.assumeIsolated(action)
        }
    }
}
