import AppKit
import Carbon.HIToolbox

/// Every longer key starts with the Esc key's byte. tmux reads bytes that follow it within `escape-time` as part of one
/// key, and OpenCode and Pi do so with those that come in the same read, so a mouse movement, a focus report, or another
/// key right behind an Esc takes it away from the CLI.
@MainActor
final class EscapeKeyPacedInput {
    /// OpenCode 1.18.35 needs 30 ms, Pi 1.1.0 and Codex 0.178 less.
    static let pauseAfterEscape = DispatchTimeInterval.milliseconds(50)

    var escapeBytes = EscapeKeyBytes.typed
    var hostTmuxAnnouncement: HostTmuxEscapeKeyAnnouncement?

    private let write: @MainActor ([UInt8]) -> Void
    private let runAfterPause: @MainActor (@escaping @MainActor () -> Void) -> Void
    private var isPausedAfterEscape = false
    private var waitingInput: [[UInt8]] = []

    init(
        runAfterPause: @escaping @MainActor (@escaping @MainActor () -> Void) -> Void = runOnMainQueueAfterPause,
        write: @escaping @MainActor ([UInt8]) -> Void
    ) {
        self.runAfterPause = runAfterPause
        self.write = write
    }

    func send(_ input: [UInt8]) {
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
        runAfterPause { [weak self] in self?.writeWaitingInput() }
    }

    private func writeWaitingInput() {
        isPausedAfterEscape = false
        while !isPausedAfterEscape, !waitingInput.isEmpty {
            writeNow(waitingInput.removeFirst())
        }
    }

    private static func runOnMainQueueAfterPause(_ action: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + pauseAfterEscape) {
            MainActor.assumeIsolated(action)
        }
    }
}
