import Foundation
import JustSessionsPhoneProtocol
import Observation

@MainActor
@Observable
final class MacConnectionModel {
    private(set) var pairedMac: PairedMac
    private(set) var connectionState: MacConnectionState = .connecting
    private(set) var sessionState = MacSessionState()
    private(set) var connectedCandidate: ConnectionCandidate?
    private(set) var lastRefusal: PhoneRefusal?

    @ObservationIgnored private let pairedMacStore: PairedMacStore
    @ObservationIgnored private let pushRegistrationStore: PushRegistrationStore
    @ObservationIgnored private let bonjourBrowser: BonjourMacBrowser
    @ObservationIgnored private let networkPathWatcher = NetworkPathWatcher()
    @ObservationIgnored private var connectionLoop: Task<Void, Never>?
    @ObservationIgnored private var activeChannel: SecureMessageChannel?
    @ObservationIgnored private var followedSessionID: String?

    init(
        pairedMac: PairedMac, pairedMacStore: PairedMacStore = PairedMacStore(),
        pushRegistrationStore: PushRegistrationStore = PushRegistrationStore()
    ) {
        self.pairedMac = pairedMac
        self.pairedMacStore = pairedMacStore
        self.pushRegistrationStore = pushRegistrationStore
        bonjourBrowser = BonjourMacBrowser(macPublicKey: pairedMac.macPublicKey)
        bonjourBrowser.onMatchesFound = { [weak self] in self?.reconnectUnlessConnected() }
        networkPathWatcher.onPathChanged = { [weak self] in self?.reconnectUnlessConnected() }
    }

    var canType: Bool { sessionState.canType }

    func start() {
        guard connectionLoop == nil, connectionState != .notTrusted else { return }
        bonjourBrowser.start()
        networkPathWatcher.start()
        connectionLoop = Task { [weak self] in await self?.runConnectionLoop() }
    }

    func stop() {
        connectionLoop?.cancel()
        connectionLoop = nil
        activeChannel?.close()
        activeChannel = nil
        bonjourBrowser.stop()
        networkPathWatcher.stop()
    }

    func unpairFromMac() async {
        try? await activeChannel?.sendAndWaitUntilProcessed(.unpair)
        stop()
    }

    func reconnectNow() {
        guard connectionState != .notTrusted else { return }
        connectionLoop?.cancel()
        connectionLoop = nil
        activeChannel?.close()
        activeChannel = nil
        if !connectionState.isConnected { connectionState = .connecting }
        start()
    }

    func follow(sessionID: String?) {
        followedSessionID = sessionID
        try? activeChannel?.send(.followTranscript(sessionID: sessionID))
    }

    @discardableResult
    func send(text: String, to sessionID: String) -> Bool {
        send(.sendText(sessionID: sessionID, text: text))
    }

    @discardableResult
    func send(key: PhoneQuickKey, to sessionID: String) -> Bool {
        send(.sendKey(sessionID: sessionID, key: key))
    }

    func clearLastRefusal() {
        lastRefusal = nil
    }

    func makeHello() -> PhoneHello {
        PhoneHello(
            deviceID: pairedMac.deviceID, token: pairedMac.token, appVersion: AppVersion.current, push: pushRegistrationStore.registration)
    }

    private func send(_ message: PhoneClientMessage) -> Bool {
        guard let activeChannel else { return false }
        do {
            try activeChannel.send(message)
            return true
        } catch {
            return false
        }
    }

    private func reconnectUnlessConnected() {
        guard connectionLoop != nil, !connectionState.isConnected, connectionState != .notTrusted else { return }
        reconnectNow()
    }

    private func runConnectionLoop() async {
        var failedRounds = 0
        while !Task.isCancelled {
            do {
                let (candidate, established) = try await connectOnce()
                failedRounds = 0
                await runSession(established, over: candidate)
                guard !Task.isCancelled, connectionState != .notTrusted else { return }
                connectionState = .connecting
                failedRounds = 1
            } catch is MacNoLongerTrustsPhone {
                connectionState = .notTrusted
                connectionLoop = nil
                return
            } catch {
                guard !Task.isCancelled else { return }
                failedRounds += 1
                connectionState = .unreachable
            }
            try? await Task.sleep(for: ReconnectSchedule.wait(afterFailedRounds: failedRounds))
        }
    }

    private func connectOnce() async throws -> (ConnectionCandidate, EstablishedControlChannel) {
        let candidates = ConnectionCandidate.candidates(
            bonjourServices: bonjourBrowser.resolvedServices, addresses: pairedMac.knownAddresses, port: pairedMac.port)
        let macPublicKey = pairedMac.macPublicKey
        let hello = makeHello()
        let winner = try await ConnectionRace.firstSuccess(
            among: candidates, stagger: .milliseconds(250),
            attempt: { candidate in try await ControlChannelOpener.open(candidate: candidate, macPublicKey: macPublicKey, hello: hello) },
            discardLateWinner: { established in established.channel.close() })
        return (winner.candidate, winner.value)
    }

    private func runSession(_ established: EstablishedControlChannel, over candidate: ConnectionCandidate) async {
        activeChannel = established.channel
        connectedCandidate = candidate
        connectionState = .connected(candidate.route)
        handle(.welcome(established.welcome))
        if let followedSessionID { try? established.channel.send(.followTranscript(sessionID: followedSessionID)) }
        do {
            for try await frame in established.channel.frames {
                if let message = frame.decodedServerMessage() { handle(message) }
            }
        } catch {}
        established.channel.close()
        if activeChannel === established.channel { activeChannel = nil }
        connectedCandidate = nil
        sessionState.markDisconnected()
    }

    private func handle(_ message: PhoneServerMessage) {
        switch sessionState.apply(message) {
        case .welcomed(let welcome):
            remember(welcome)
        case .notTrusted:
            connectionState = .notTrusted
            connectionLoop?.cancel()
            connectionLoop = nil
            activeChannel?.close()
        case .refused(let refusal):
            lastRefusal = refusal
        case nil:
            break
        }
    }

    private func remember(_ welcome: PhoneWelcome) {
        var updated = pairedMac
        updated.macName = welcome.macName
        updated.canType = welcome.canType
        if !welcome.endpoints.isEmpty { updated.welcomeEndpoints = welcome.endpoints }
        guard updated != pairedMac else { return }
        pairedMac = updated
        try? pairedMacStore.save(updated)
    }
}
