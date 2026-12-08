import Foundation
import JustSessionsPhoneProtocol
import Observation

@MainActor
@Observable
final class PhoneAppModel {
    private(set) var connection: MacConnectionModel?
    var replacementPairingLink: PhonePairingLink?
    let pairing: PairingFlowModel
    let appLock = AppLockModel()
    @ObservationIgnored private let pairedMacStore: PairedMacStore

    init(pairedMacStore: PairedMacStore = PairedMacStore()) {
        self.pairedMacStore = pairedMacStore
        pairing = PairingFlowModel(pairedMacStore: pairedMacStore)
        #if DEBUG
            if LaunchOptions.resetsPairing { try? pairedMacStore.remove() }
        #endif
        if let pairedMac = pairedMacStore.load() { connection = MacConnectionModel(pairedMac: pairedMac, pairedMacStore: pairedMacStore) }
        pairing.onPaired = { [weak self] pairedMac in self?.didPair(pairedMac) }
        #if DEBUG
            if connection == nil, let link = LaunchOptions.pairingLink.flatMap(PhonePairingLink.init(url:)) { pairing.pair(using: link) }
        #endif
    }

    func handleOpenedURL(_ url: URL) {
        guard let link = PhonePairingLink(url: url) else { return }
        if connection == nil {
            pairing.handleOpenedLink(url)
        } else {
            replacementPairingLink = link
        }
    }

    func replacePairing(with link: PhonePairingLink) {
        unpair()
        pairing.handleOpenedLink(link.url)
    }

    func unpair() {
        let previousConnection = connection
        connection = nil
        try? pairedMacStore.remove()
        pairing.showInstructions()
        Task { await previousConnection?.unpairFromMac() }
    }

    private func didPair(_ pairedMac: PairedMac) {
        let connection = MacConnectionModel(pairedMac: pairedMac, pairedMacStore: pairedMacStore)
        self.connection = connection
        connection.start()
        pairing.showInstructions()
    }
}
