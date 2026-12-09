import Foundation
import JustSessionsPhoneProtocol

@MainActor
final class PhoneAccessClient {
    let connection: PhoneAccessConnection
    private weak var service: PhoneAccessService?
    private(set) var phoneID: String?
    private var pairingClaim: PhonePairingClaim?
    private var follower: PhoneSessionFollower?
    private var terminal: PhoneTerminalBridge?

    init(connection: PhoneAccessConnection, service: PhoneAccessService) {
        self.connection = connection
        self.service = service
    }

    func start() {
        connection.onMessage = { [weak self] message in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.handle(message) } }
        }
        connection.onClose = { [weak self] in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.closed() } }
        }
        connection.start()
    }

    func close() {
        connection.close()
        closed()
    }

    func sendSessions() {
        guard phoneID != nil, let service else { return }
        connection.send(.sessions(service.runningSessions.map(\.summary), tabs: service.tabLayout))
    }

    func refresh() {
        follower?.refresh()
        terminal?.refresh()
    }

    private func closed() {
        if let pairingClaim {
            self.pairingClaim = nil
            service?.answerPendingPairing(allowing: false, pairingID: pairingClaim.pending.id)
        }
        follower = nil
        terminal?.stop()
        terminal = nil
        guard let service else { return }
        service.clientClosed(self)
    }

    private func handle(_ message: PhoneClientMessage) {
        guard let service else { return }
        switch message {
        case .hello(let hello):
            guard phoneID == nil, pairingClaim == nil, let phone = service.authenticate(hello) else {
                refuseAndClose(.notTrusted)
                return
            }
            authenticated(as: phone.id)
            connection.send(.welcome(service.welcome(for: phone)))
            sendSessions()
        case .pair(let request):
            guard phoneID == nil, pairingClaim == nil else { return }
            guard let claim = service.claimPairingOffer(with: request) else {
                refuseAndClose(.pairingDeclined)
                return
            }
            pairingClaim = claim
            Task {
                let grant = await service.grant(for: claim)
                guard self.pairingClaim?.pending.id == claim.pending.id else { return }
                self.pairingClaim = nil
                guard let grant else {
                    self.refuseAndClose(.pairingDeclined)
                    return
                }
                self.authenticated(as: grant.deviceID)
                self.connection.send(.paired(grant))
                self.sendSessions()
            }
        default:
            guard let phoneID, let phone = service.phone(withID: phoneID) else {
                refuseAndClose(.notTrusted)
                return
            }
            handleAuthenticated(message, from: phone, service: service)
        }
    }

    private func handleAuthenticated(_ message: PhoneClientMessage, from phone: PairedPhone, service: PhoneAccessService) {
        switch message {
        case .hello, .pair:
            return
        case .followTranscript(let sessionID):
            follower = sessionID.map { PhoneSessionFollower(tmuxSessionName: $0, connection: connection, service: service) }
            follower?.refresh()
        case .sendText(let sessionID, let text):
            guard phone.canType else { return connection.send(.refused(.viewOnly)) }
            run(in: sessionID, service: service) { $0.send(text, to: sessionID) }
        case .sendKey(let sessionID, let key):
            guard phone.canType else { return connection.send(.refused(.viewOnly)) }
            run(in: sessionID, service: service) { $0.press(key, in: sessionID) }
        case .attachTerminal(let sessionID, let size):
            terminal?.stop()
            terminal = nil
            guard service.runningSession(named: sessionID) != nil, let commands = service.tmuxCommands() else {
                return connection.send(.refused(.sessionNotFound))
            }
            let bridge = PhoneTerminalBridge(
                tmuxSessionName: sessionID, commands: commands, connection: connection, acceptsInput: phone.canType)
            terminal = bridge
            bridge.start(phoneSize: size)
        case .resizeTerminal(let size):
            terminal?.phoneResized(to: size)
        case .unpair:
            service.removePhone(withID: phone.id)
        }
    }

    private func run(in sessionID: String, service: PhoneAccessService, _ command: @escaping @Sendable (PhoneTmuxCommands) -> Bool) {
        guard service.runningSession(named: sessionID) != nil, let commands = service.tmuxCommands() else {
            return connection.send(.refused(.sessionNotFound))
        }
        let follower = follower
        Task.detached(priority: .userInitiated) {
            _ = command(commands)
            await follower?.inputSent()
        }
    }

    private func authenticated(as phoneID: String) {
        self.phoneID = phoneID
        connection.markAuthenticated()
        service?.updateConnectedPhones()
    }

    private func refuseAndClose(_ reason: PhoneRefusal) {
        connection.send(.refused(reason))
        connection.close()
    }
}
