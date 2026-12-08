import Foundation
import JustSessionsPhoneProtocol
import Testing

struct PhoneMessageCodingTests {
    private func roundTrip<Message: Codable & Equatable>(_ message: Message) throws -> Message {
        try PhoneProtocolCoding.makeDecoder().decode(Message.self, from: try PhoneProtocolCoding.makeEncoder().encode(message))
    }

    @Test func everyClientMessageSurvivesEncoding() throws {
        let push = PhonePushRegistration(deviceToken: "abc", environment: .sandbox)
        let messages: [PhoneClientMessage] = [
            .hello(PhoneHello(deviceID: "device", token: "token", appVersion: "1.0", push: push)),
            .pair(PhonePairingRequest(code: "code", deviceName: "iPhone", push: nil)),
            .followTranscript(sessionID: "justsessions-claude-1"),
            .followTranscript(sessionID: nil),
            .sendText(sessionID: "justsessions-claude-1", text: "yes, push it"),
            .sendKey(sessionID: "justsessions-claude-1", key: .backTab),
            .attachTerminal(sessionID: "justsessions-claude-1", size: PhoneTerminalSize(columns: 50, rows: 30)),
            .resizeTerminal(PhoneTerminalSize(columns: 60, rows: 20)),
            .unpair,
        ]
        for message in messages { #expect(try roundTrip(message) == message) }
    }

    @Test func everyServerMessageSurvivesEncoding() throws {
        let welcome = PhoneWelcome(macName: "Studio", canType: false, endpoints: ["192.168.1.2", "100.100.1.2"])
        let since = Date(timeIntervalSince1970: 1_800_000_000)
        let messages: [PhoneServerMessage] = [
            .welcome(welcome),
            .paired(PhonePairingGrant(deviceID: "device", token: "token", pushKey: Data(repeating: 7, count: 32), welcome: welcome)),
            .sessions([
                PhoneSessionSummary(
                    id: "justsessions-claude-1", toolName: "Claude Code", title: "Refactor", projectName: "app", status: .waiting,
                    wait: PhoneSessionWait(reason: "Run git push?", since: since))
            ]),
            .transcript(sessionID: "justsessions-claude-1", messages: [PhoneTranscriptMessage(role: .assistant, text: "Done.")]),
            .screen(sessionID: "justsessions-claude-1", lines: ["❯ 1. Yes", "  2. No"]),
            .refused(.viewOnly),
            .terminalSize(PhoneTerminalSize(columns: 200, rows: 50)),
        ]
        for message in messages { #expect(try roundTrip(message) == message) }
    }

    @Test func quickKeysNameTmuxKeys() {
        #expect(PhoneQuickKey.allCases.map(\.tmuxKeyName) == ["Escape", "Up", "Down", "Enter", "Tab", "BTab", "C-c"])
    }
}
