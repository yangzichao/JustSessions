import CryptoKit
import Foundation
import JustSessionsPhoneProtocol
import SystemConfiguration

enum PhoneAccessStatus: Equatable, Sendable {
    case off
    case starting
    case listening
    case failed(String)
}

@MainActor
final class PhoneAccessService: ObservableObject {
    static let shared = PhoneAccessService()
    static let enabledDefaultsKey = "phoneAccess.enabled"
    static let keepsMacAwakeDefaultsKey = "phoneAccess.keepsMacAwake"
    static let refreshInterval: Duration = .seconds(1)

    @Published private(set) var isEnabled: Bool
    @Published private(set) var keepsMacAwake: Bool
    @Published private(set) var status = PhoneAccessStatus.off
    @Published var pairedPhones: [PairedPhone] = []
    @Published private(set) var connectedPhoneIDs: Set<String> = []
    @Published var pairingOffer: PhonePairingOffer?
    @Published var pendingPairing: PendingPhonePairing?
    @Published private(set) var networkAddresses: [PhoneAccessNetworkAddress] = []

    private let defaults: UserDefaults
    private var listener: PhoneAccessListener?
    private(set) var macKey: Curve25519.KeyAgreement.PrivateKey?
    private var phoneFile: PairedPhoneFile?
    private var clients: [ObjectIdentifier: PhoneAccessClient] = [:]
    private var refreshTask: Task<Void, Never>?
    private(set) var runningSessions: [PhoneRunningSession] = []
    private(set) var tabLayout = PhoneTabLayout(windows: [])
    var pendingPairingAnswer: AsyncStream<Bool>.Continuation?
    var recentPushKeys: [String: Date] = [:]
    private let sleepAssertion = PhoneAccessSleepAssertion()
    private var refreshCount = 0

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isEnabled = defaults.bool(forKey: Self.enabledDefaultsKey)
        keepsMacAwake = defaults.object(forKey: Self.keepsMacAwakeDefaultsKey) as? Bool ?? true
    }

    func start() {
        if isEnabled { startServing() }
    }

    func stop() {
        stopServing()
    }

    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        isEnabled = enabled
        defaults.set(enabled, forKey: Self.enabledDefaultsKey)
        enabled ? startServing() : stopServing()
    }

    func setKeepsMacAwake(_ keepsAwake: Bool) {
        keepsMacAwake = keepsAwake
        defaults.set(keepsAwake, forKey: Self.keepsMacAwakeDefaultsKey)
        sleepAssertion.update(shouldHold: isEnabled && keepsAwake)
    }

    var macName: String {
        (SCDynamicStoreCopyComputerName(nil, nil) as String?) ?? "Mac"
    }

    private func startServing() {
        guard listener == nil else { return }
        status = .starting
        do {
            let directory = try PhoneAccessStorageDirectory.url()
            let key = try PhoneAccessMacKey.loadOrCreate(in: directory)
            let file = PairedPhoneFile(url: directory.appendingPathComponent("paired-phones.json"))
            macKey = key
            phoneFile = file
            pairedPhones = file.load()
            let listener = try PhoneAccessListener(port: PhoneAccessConstants.defaultPort, macName: macName, macKey: key)
            self.listener = listener
            listener.start(
                onStatus: { [weak self] status in
                    DispatchQueue.main.async { MainActor.assumeIsolated { self?.listenerChanged(to: status) } }
                },
                onConnection: { [weak self] connection in
                    DispatchQueue.main.async { MainActor.assumeIsolated { self?.accept(connection) } }
                }
            )
        } catch {
            status = .failed(error.localizedDescription)
            return
        }
        networkAddresses = PhoneAccessNetworkAddresses.current()
        sleepAssertion.update(shouldHold: keepsMacAwake)
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.refreshInterval)
                self?.refresh()
            }
        }
    }

    private func stopServing() {
        refreshTask?.cancel()
        refreshTask = nil
        listener?.stop()
        listener = nil
        for client in clients.values { client.close() }
        clients = [:]
        connectedPhoneIDs = []
        pairingOffer = nil
        answerPendingPairing(allowing: false)
        sleepAssertion.update(shouldHold: false)
        status = .off
    }

    private func listenerChanged(to listenerStatus: PhoneAccessListener.Status) {
        guard listener != nil else { return }
        switch listenerStatus {
        case .starting: status = .starting
        case .listening: status = .listening
        case .failed(let message): status = .failed(message)
        }
    }

    private func accept(_ connection: PhoneAccessConnection) {
        guard listener != nil else {
            connection.close()
            return
        }
        let client = PhoneAccessClient(connection: connection, service: self)
        clients[ObjectIdentifier(client)] = client
        client.start()
    }

    func clientClosed(_ client: PhoneAccessClient) {
        clients[ObjectIdentifier(client)] = nil
        updateConnectedPhones()
    }

    func updateConnectedPhones() {
        connectedPhoneIDs = Set(clients.values.compactMap(\.phoneID))
    }

    private func refresh() {
        refreshCount += 1
        let stores = WorkspaceWindowRegistry.shared.stores
        let sessions = PhoneSessionCatalog.runningSessions(in: stores)
        let layout = PhoneTabLayoutCatalog.layout(in: stores, openableSessionIDs: Set(sessions.map(\.tmuxSessionName)))
        let sessionsChanged = sessions.map(\.summary) != runningSessions.map(\.summary) || layout != tabLayout
        runningSessions = sessions
        tabLayout = layout
        for client in clients.values {
            if sessionsChanged { client.sendSessions() }
            client.refresh()
        }
        if let pairingOffer, pairingOffer.isExpired(at: .now) { self.pairingOffer = nil }
        if refreshCount % 30 == 0 {
            networkAddresses = PhoneAccessNetworkAddresses.current()
            sleepAssertion.update(shouldHold: keepsMacAwake)
        }
    }

    func runningSession(named tmuxSessionName: String) -> PhoneRunningSession? {
        runningSessions.first { $0.tmuxSessionName == tmuxSessionName }
    }

    func tmuxCommands() -> PhoneTmuxCommands? {
        WorkspaceWindowRegistry.shared.stores.first?.commandResolver.thisMacTmuxServer().map(PhoneTmuxCommands.init(server:))
    }

    func welcome(for phone: PairedPhone) -> PhoneWelcome {
        PhoneWelcome(macName: macName, canType: phone.canType, endpoints: networkAddresses.map(\.address))
    }

    func phone(withID phoneID: String) -> PairedPhone? {
        pairedPhones.first { $0.id == phoneID }
    }

    func authenticate(_ hello: PhoneHello) -> PairedPhone? {
        guard let index = pairedPhones.firstIndex(where: { $0.id == hello.deviceID }), pairedPhones[index].accepts(token: hello.token)
        else { return nil }
        pairedPhones[index].lastConnectedAt = .now
        if let push = hello.push { pairedPhones[index].pushRegistration = push }
        savePairedPhones()
        return pairedPhones[index]
    }

    func setCanType(_ canType: Bool, forPhoneWithID phoneID: String) {
        guard let index = pairedPhones.firstIndex(where: { $0.id == phoneID }) else { return }
        pairedPhones[index].canType = canType
        savePairedPhones()
        let welcome = welcome(for: pairedPhones[index])
        for client in clients.values where client.phoneID == phoneID { client.connection.send(.welcome(welcome)) }
    }

    func removePhone(withID phoneID: String) {
        pairedPhones.removeAll { $0.id == phoneID }
        savePairedPhones()
        for client in clients.values where client.phoneID == phoneID { client.close() }
    }

    func savePairedPhones() {
        try? phoneFile?.save(pairedPhones)
    }
}
