import Foundation
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

@MainActor
struct PhoneTmuxCommandsTests {
    private func startEchoSession(in sandbox: ThisMacTmuxSandbox) -> String {
        let name = "justsessions-claude-\(UUID().uuidString.lowercased())"
        _ = sandbox.tmuxOutput([
            "-f", "/dev/null", "new-session", "-d", "-s", name, "--",
            "/bin/sh", "-c", #"while IFS= read -r line; do printf 'got:%s\n' "$line"; done"#,
        ])
        _ = sandbox.tmuxOutput(["set-option", "-g", "status", "off"])
        return name
    }

    @Test func textTheSessionReceivesEndsWithEnterAndKeepsItsSemicolons() async throws {
        guard let sandbox = try ThisMacTmuxSandbox.make() else { return }
        defer { sandbox.tearDown() }
        let name = startEchoSession(in: sandbox)
        let commands = PhoneTmuxCommands(server: sandbox.server)
        let sent = await Task.detached { commands.send("yes; push it;", to: name) }.value
        #expect(sent)
        let echoed = await sandbox.waitUntil { commands.bottomLines(of: name, count: 15)?.contains("got:yes; push it;") == true }
        #expect(echoed, "screen: \(commands.bottomLines(of: name, count: 15) ?? [])")
        #expect(commands.press(.up, in: name))
        #expect(
            commands.layout(of: name)
                == PhoneTmuxSessionLayout(attachedClientCount: 0, windowSize: PhoneTerminalSize(columns: 80, rows: 24)))
        #expect(commands.bottomLines(of: "justsessions-claude-missing", count: 15) == nil)
    }

    @Test func textAndKeysReachASessionWhoseTabIsScrolledUp() async throws {
        guard let sandbox = try ThisMacTmuxSandbox.make() else { return }
        defer { sandbox.tearDown() }
        let name = startEchoSession(in: sandbox)
        let commands = PhoneTmuxCommands(server: sandbox.server)
        func scrollUp() { _ = sandbox.tmuxOutput(["copy-mode", "-t", "=\(name):"]) }

        scrollUp()
        #expect(await Task.detached { commands.send("from the phone", to: name) }.value)
        #expect(await sandbox.waitUntil { commands.bottomLines(of: name, count: 5)?.contains("got:from the phone") == true })

        scrollUp()
        #expect(commands.press(.enter, in: name))
        #expect(await sandbox.waitUntil { commands.bottomLines(of: name, count: 1) == ["got:"] })
    }

    @Test func aPhoneClientKeepsTheMacTabSizeWhenItIgnoresSize() async throws {
        guard let sandbox = try ThisMacTmuxSandbox.make() else { return }
        defer { sandbox.tearDown() }
        let name = startEchoSession(in: sandbox)
        let commands = PhoneTmuxCommands(server: sandbox.server)
        let queue = DispatchQueue(label: "phone-terminal-test")
        let macTerminal = PhoneTerminalPseudoTerminal(
            server: sandbox.server, sessionName: name, ignoresSize: false, size: PhoneTerminalSize(columns: 120, rows: 40),
            queue: queue, onOutput: { _ in }, onExit: {})
        let macClient = try #require(macTerminal)
        defer { macClient.terminate() }
        let macSized = await sandbox.waitUntil { commands.layout(of: name)?.windowSize == PhoneTerminalSize(columns: 120, rows: 40) }
        #expect(macSized)

        let output = LockedValue(Data())
        let phoneTerminal = PhoneTerminalPseudoTerminal(
            server: sandbox.server, sessionName: name, ignoresSize: true, size: PhoneTerminalSize(columns: 40, rows: 12),
            queue: queue, onOutput: { bytes in output.update { $0.append(bytes) } }, onExit: {})
        let phoneClient = try #require(phoneTerminal)
        defer { phoneClient.terminate() }
        let attached = await sandbox.waitUntil { commands.layout(of: name)?.attachedClientCount == 2 }
        #expect(attached)
        phoneClient.write(Data("hello\r".utf8))
        let echoed = await sandbox.waitUntil { commands.bottomLines(of: name, count: 5)?.contains("got:hello") == true }
        #expect(echoed)
        #expect(commands.layout(of: name)?.windowSize == PhoneTerminalSize(columns: 120, rows: 40))
        #expect(!output.value.isEmpty)
    }

    @Test func aPhoneClientThatAttachedFirstStopsSizingTheWindowOnceAMacClientJoins() async throws {
        guard let sandbox = try ThisMacTmuxSandbox.make() else { return }
        defer { sandbox.tearDown() }
        let name = startEchoSession(in: sandbox)
        let commands = PhoneTmuxCommands(server: sandbox.server)
        let queue = DispatchQueue(label: "phone-terminal-test")
        let phoneTerminal = PhoneTerminalPseudoTerminal(
            server: sandbox.server, sessionName: name, ignoresSize: false, size: PhoneTerminalSize(columns: 40, rows: 12),
            queue: queue, onOutput: { _ in }, onExit: {})
        let phoneClient = try #require(phoneTerminal)
        defer { phoneClient.terminate() }
        let phoneTTY = try #require(phoneClient.clientTTYPath)
        let phoneSized = await sandbox.waitUntil { commands.layout(of: name)?.windowSize == PhoneTerminalSize(columns: 40, rows: 12) }
        #expect(phoneSized)
        #expect(commands.otherClientCount(in: name, besides: phoneTTY) == 0)

        let macTerminal = PhoneTerminalPseudoTerminal(
            server: sandbox.server, sessionName: name, ignoresSize: false, size: PhoneTerminalSize(columns: 120, rows: 40),
            queue: queue, onOutput: { _ in }, onExit: {})
        let macClient = try #require(macTerminal)
        defer { macClient.terminate() }
        let macJoined = await sandbox.waitUntil { commands.otherClientCount(in: name, besides: phoneTTY) == 1 }
        #expect(macJoined)
        #expect(commands.setIgnoresSize(true, forClient: phoneTTY))
        phoneClient.write(Data("from the phone\r".utf8))
        let echoed = await sandbox.waitUntil { commands.bottomLines(of: name, count: 5)?.contains("got:from the phone") == true }
        #expect(echoed)
        #expect(commands.layout(of: name)?.windowSize == PhoneTerminalSize(columns: 120, rows: 40))

        macClient.terminate()
        let macLeft = await sandbox.waitUntil { commands.otherClientCount(in: name, besides: phoneTTY) == 0 }
        #expect(macLeft)
        #expect(commands.setIgnoresSize(false, forClient: phoneTTY))
        phoneClient.resize(to: PhoneTerminalSize(columns: 44, rows: 14))
        let phoneSizedAgain = await sandbox.waitUntil {
            commands.layout(of: name)?.windowSize == PhoneTerminalSize(columns: 44, rows: 14)
        }
        #expect(phoneSizedAgain)
    }

    @Test func tmuxNeverAsksThePhoneTerminalForItsSize() async throws {
        guard let sandbox = try ThisMacTmuxSandbox.make() else { return }
        defer { sandbox.tearDown() }
        let name = startEchoSession(in: sandbox)
        let commands = PhoneTmuxCommands(server: sandbox.server)
        let output = LockedValue(Data())
        let phoneTerminal = PhoneTerminalPseudoTerminal(
            server: sandbox.server, sessionName: name, ignoresSize: false, size: PhoneTerminalSize(columns: 40, rows: 12),
            queue: DispatchQueue(label: "phone-terminal-test"), onOutput: { bytes in output.update { $0.append(bytes) } },
            onExit: {})
        let phoneClient = try #require(phoneTerminal)
        defer { phoneClient.terminate() }
        let phoneSized = await sandbox.waitUntil { commands.layout(of: name)?.windowSize == PhoneTerminalSize(columns: 40, rows: 12) }
        #expect(phoneSized)
        phoneClient.resize(to: PhoneTerminalSize(columns: 44, rows: 14))
        let resized = await sandbox.waitUntil { commands.layout(of: name)?.windowSize == PhoneTerminalSize(columns: 44, rows: 14) }
        #expect(resized)
        #expect(output.value.range(of: Data("\u{1B}[18t".utf8)) == nil)
    }
}
