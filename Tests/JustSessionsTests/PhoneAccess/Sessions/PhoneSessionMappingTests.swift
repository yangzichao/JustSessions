import Foundation
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

@MainActor
struct PhoneSessionMappingTests {
    private let since = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func aCLIWaitingOnYouShowsItsReasonAndStart() {
        let summary = PhoneSessionCatalog.summary(
            id: "justsessions-claude-1", provider: .claude, title: "Refactor", projectName: "app",
            activity: .needsInput(reason: "Run git push?"), waitingSince: since)
        #expect(summary.status == .waiting)
        #expect(summary.wait == PhoneSessionWait(reason: "Run git push?", since: since))
        #expect(summary.toolName == ConversationProvider.claude.rawValue)
    }

    @Test func workingAndIdleCLIsHaveNoWait() {
        let working = PhoneSessionCatalog.summary(
            id: "a", provider: .codex, title: "t", projectName: "p", activity: .working, waitingSince: since)
        let idle = PhoneSessionCatalog.summary(id: "b", provider: .codex, title: "t", projectName: "p", activity: nil, waitingSince: since)
        #expect(working.status == .working && working.wait == nil)
        #expect(idle.status == .idle && idle.wait == nil)
    }

    @Test func theTranscriptKeepsMessagesAndToolCallsInOrder() {
        let entries = [
            TranscriptEntry(id: 1, content: .userMessage("Refactor the store"), timestamp: nil, startsTurn: true),
            TranscriptEntry(id: 2, content: .toolCalls(["Read Store.swift", "Edit Store.swift"]), timestamp: nil, startsTurn: true),
            TranscriptEntry(id: 3, content: .note("Compacted"), timestamp: nil, startsTurn: false),
            TranscriptEntry(id: 4, content: .assistantMessage("  Done.  "), timestamp: nil, startsTurn: false),
            TranscriptEntry(id: 5, content: .assistantMessage("   "), timestamp: nil, startsTurn: false),
        ]
        #expect(
            PhoneTranscriptReader.messages(in: entries) == [
                PhoneTranscriptMessage(role: .user, text: "Refactor the store"),
                PhoneTranscriptMessage(role: .tool, text: "Read Store.swift\nEdit Store.swift"),
                PhoneTranscriptMessage(role: .assistant, text: "Done."),
            ])
    }

    @Test func tmuxLayoutReadsAttachedClientsAndWindowSize() {
        #expect(
            PhoneTmuxSessionLayout(displayMessageOutput: "1 200 50\n")
                == PhoneTmuxSessionLayout(attachedClientCount: 1, windowSize: PhoneTerminalSize(columns: 200, rows: 50)))
        #expect(PhoneTmuxSessionLayout(displayMessageOutput: "0 0 0") == nil)
        #expect(PhoneTmuxSessionLayout(displayMessageOutput: "") == nil)
    }

    @Test func recognizesTailscaleAndLinkLocalAddresses() {
        #expect(PhoneAccessNetworkAddress(address: "100.101.1.2", interfaceName: "utun4").isTailscale)
        #expect(!PhoneAccessNetworkAddress(address: "100.20.1.2", interfaceName: "en0").isTailscale)
        #expect(!PhoneAccessNetworkAddress(address: "192.168.1.2", interfaceName: "en0").isTailscale)
        #expect(PhoneAccessNetworkAddress(address: "169.254.3.4", interfaceName: "en5").isLinkLocal)
    }

    @Test func thePrimaryInterfaceComesFirstThenVPNsThenTailscaleThenVirtualMachineBridges() {
        let bridge = PhoneAccessNetworkAddress(address: "192.168.252.1", interfaceName: "bridge100")
        let tailscale = PhoneAccessNetworkAddress(address: "100.101.1.2", interfaceName: "utun4")
        let wiFi = PhoneAccessNetworkAddress(address: "172.20.20.20", interfaceName: "en0")
        let ethernet = PhoneAccessNetworkAddress(address: "10.0.0.5", interfaceName: "en7")
        let vpn = PhoneAccessNetworkAddress(address: "10.8.0.2", interfaceName: "utun6")
        let ordered = PhoneAccessNetworkAddress.phoneReachableOrder(
            [bridge, tailscale, vpn, ethernet, wiFi], primaryInterfaceName: "en7")
        #expect(ordered == [ethernet, wiFi, vpn, tailscale, bridge])
    }
}
