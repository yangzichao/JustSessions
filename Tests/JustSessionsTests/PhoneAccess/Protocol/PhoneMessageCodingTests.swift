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
            .sessions(
                [
                    PhoneSessionSummary(
                        id: "justsessions-claude-1", toolName: "Claude Code", title: "Refactor", projectName: "app", status: .waiting,
                        wait: PhoneSessionWait(reason: "Run git push?", since: since))
                ],
                tabs: tabLayout
            ),
            .sessions([], tabs: nil),
            .transcript(sessionID: "justsessions-claude-1", messages: [PhoneTranscriptMessage(role: .assistant, text: "Done.")]),
            .screen(sessionID: "justsessions-claude-1", lines: ["❯ 1. Yes", "  2. No"]),
            .refused(.viewOnly),
            .terminalSize(PhoneTerminalSize(columns: 200, rows: 50)),
        ]
        for message in messages { #expect(try roundTrip(message) == message) }
    }

    @Test func sessionsFromAMacThatSendsNoTabsDecodeWithoutTabs() throws {
        let payload = #"{"type":"sessions","sessions":[]}"#
        let message = try PhoneProtocolCoding.makeDecoder().decode(PhoneServerMessage.self, from: Data(payload.utf8))
        #expect(message == .sessions([], tabs: nil))
    }

    @Test func sessionsKeepTheirListWhenTheTabsCannotBeRead() throws {
        let payload =
            #"{"type":"sessions","sessions":[],"tabs":{"windows":[{"groups":[{"id":"/app","projectName":"app","colorIndex":0,"tabs":[{"id":"1","title":"New","status":"sleeping"}]}]}]}}"#
        let message = try PhoneProtocolCoding.makeDecoder().decode(PhoneServerMessage.self, from: Data(payload.utf8))
        #expect(message == .sessions([], tabs: nil))
    }

    private var tabLayout: PhoneTabLayout {
        let claudeTab = PhoneTab(
            id: "tab-1", title: "Refactor", toolName: "Claude Code", sessionID: "justsessions-claude-1", status: .waiting)
        let shellTab = PhoneTab(id: "tab-2", title: "zsh", toolName: nil, sessionID: nil, status: .ended)
        let localGroup = PhoneTabGroup(
            id: "/Users/me/app", projectName: "app", sshDestination: nil, colorIndex: 3, tabs: [claudeTab, shellTab])
        let remoteTab = PhoneTab(id: "tab-3", title: "Deploy", toolName: "Codex", sessionID: nil, status: .finishedUnseen)
        let remoteGroup = PhoneTabGroup(
            id: "ssh://devbox/srv/api", projectName: "api", sshDestination: "devbox", colorIndex: 0, tabs: [remoteTab])
        return PhoneTabLayout(windows: [
            PhoneTabWindow(groups: [localGroup], selectedTabID: "tab-1"),
            PhoneTabWindow(groups: [remoteGroup], selectedTabID: nil),
        ])
    }

    @Test func quickKeysNameTmuxKeys() {
        #expect(PhoneQuickKey.allCases.map(\.tmuxKeyName) == ["Escape", "Up", "Down", "Enter", "Tab", "BTab", "C-c"])
    }
}
