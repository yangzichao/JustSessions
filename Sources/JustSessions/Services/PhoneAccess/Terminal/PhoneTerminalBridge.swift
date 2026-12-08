import Foundation
import JustSessionsPhoneProtocol

@MainActor
final class PhoneTerminalBridge {
    let tmuxSessionName: String
    private let commands: PhoneTmuxCommands
    private let connection: PhoneAccessConnection
    private let acceptsInput: Bool
    private let outputQueue = DispatchQueue(label: "dev.zichaoyang.justsessions.phone-terminal")
    private var pseudoTerminal: PhoneTerminalPseudoTerminal?
    private var followsMacSize = false
    private var phoneSize = PhoneTerminalSize(columns: 80, rows: 24)
    private var terminalSize: PhoneTerminalSize?
    private var isCheckingLayout = false

    init(tmuxSessionName: String, commands: PhoneTmuxCommands, connection: PhoneAccessConnection, acceptsInput: Bool) {
        self.tmuxSessionName = tmuxSessionName
        self.commands = commands
        self.connection = connection
        self.acceptsInput = acceptsInput
    }

    func start(phoneSize: PhoneTerminalSize) {
        self.phoneSize = phoneSize
        let commands = commands
        let sessionName = tmuxSessionName
        Task {
            let layout = await Task.detached { commands.layout(of: sessionName) }.value
            guard let layout else { return self.connection.send(.refused(.terminalUnavailable)) }
            self.attach(layout: layout, phoneSize: phoneSize)
        }
    }

    func phoneResized(to size: PhoneTerminalSize) {
        phoneSize = size
        guard !followsMacSize else { return }
        pseudoTerminal?.resize(to: size)
        sendSize(size)
    }

    func refresh() {
        guard !isCheckingLayout, let clientTTYPath = pseudoTerminal?.clientTTYPath else { return }
        isCheckingLayout = true
        let commands = commands
        let sessionName = tmuxSessionName
        let followedMacSize = followsMacSize
        Task {
            let sizing = await Task.detached {
                Self.currentSizing(
                    commands: commands, sessionName: sessionName, clientTTYPath: clientTTYPath, followedMacSize: followedMacSize)
            }.value
            self.isCheckingLayout = false
            guard let sizing, self.pseudoTerminal != nil else { return }
            self.followsMacSize = sizing.followsMacSize
            let size = sizing.followsMacSize ? sizing.windowSize : self.phoneSize
            guard size != self.terminalSize else { return }
            self.pseudoTerminal?.resize(to: size)
            self.sendSize(size)
        }
    }

    nonisolated private static func currentSizing(
        commands: PhoneTmuxCommands, sessionName: String, clientTTYPath: String, followedMacSize: Bool
    ) -> (followsMacSize: Bool, windowSize: PhoneTerminalSize)? {
        guard let otherClientCount = commands.otherClientCount(in: sessionName, besides: clientTTYPath) else { return nil }
        let followsMacSize = otherClientCount > 0
        if followsMacSize != followedMacSize, !commands.setIgnoresSize(followsMacSize, forClient: clientTTYPath) { return nil }
        guard let layout = commands.layout(of: sessionName) else { return nil }
        return (followsMacSize, layout.windowSize)
    }

    func stop() {
        connection.setTerminalInputHandler(nil)
        pseudoTerminal?.terminate()
        pseudoTerminal = nil
    }

    private func attach(layout: PhoneTmuxSessionLayout, phoneSize: PhoneTerminalSize) {
        followsMacSize = layout.attachedClientCount > 0
        let size = followsMacSize ? layout.windowSize : phoneSize
        let connection = connection
        guard
            let pseudoTerminal = PhoneTerminalPseudoTerminal(
                server: commands.server,
                sessionName: tmuxSessionName,
                ignoresSize: followsMacSize,
                size: size,
                queue: outputQueue,
                onOutput: { connection.sendTerminalBytes($0) },
                onExit: { connection.send(.refused(.terminalUnavailable)) }
            )
        else { return connection.send(.refused(.terminalUnavailable)) }
        self.pseudoTerminal = pseudoTerminal
        if acceptsInput { connection.setTerminalInputHandler { pseudoTerminal.write($0) } }
        sendSize(size)
    }

    private func sendSize(_ size: PhoneTerminalSize) {
        terminalSize = size
        connection.send(.terminalSize(size))
    }
}
