import Testing

@testable import JustSessions

@MainActor
struct HostTmuxEscapeKeyAnnouncementTests {
    private static let announcement = "\u{1B}]7727;justsessions-tmux-reads-encoded-esc\u{07}"

    @Test(arguments: [1, 7, 4096])
    func escIsEncodedOnceTheHostAnnouncesItsTmuxHoweverItsOutputIsSplit(byteCountPerRead: Int) {
        let input = Self.listeningInput()
        let output = Array("Welcome to devbox\r\n\u{1B}]0;title\u{07}\u{1B}\(Self.announcement)\u{1B}[?1049h".utf8)

        for start in stride(from: 0, to: output.count, by: byteCountPerRead) {
            input.outputArrived(output[start..<min(start + byteCountPerRead, output.count)])
        }

        #expect(input.escapeBytes == EscapeKeyBytes.readByTmuxWhateverFollows)
        #expect(input.hostTmuxAnnouncement == nil)
    }

    @Test func escStaysAsTypedWithoutTheAnnouncement() {
        let input = Self.listeningInput()

        input.outputArrived(Array("Welcome to devbox\r\n\u{1B}[?1049h".utf8)[...])

        #expect(input.escapeBytes == EscapeKeyBytes.typed)
    }

    @Test func anAnnouncementLongAfterTheTabStartedIsTheCLIsOwnOutput() {
        let input = Self.listeningInput()

        input.outputArrived(Array(repeating: UInt8(ascii: "x"), count: 70_000)[...])
        input.outputArrived(Array(Self.announcement.utf8)[...])

        #expect(input.hostTmuxAnnouncement == nil)
        #expect(input.escapeBytes == EscapeKeyBytes.typed)
    }

    private static func listeningInput() -> EscapeKeyPacedInput {
        let input = EscapeKeyPacedInput { _ in }
        input.hostTmuxAnnouncement = HostTmuxEscapeKeyAnnouncement()
        return input
    }
}
