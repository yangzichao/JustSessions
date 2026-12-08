import Foundation
import JustSessionsPhoneProtocol
import Observation
import UIKit

@MainActor
@Observable
final class PairingFlowModel {
    private(set) var step: PairingStep = .instructions
    @ObservationIgnored var onPaired: ((PairedMac) -> Void)?
    @ObservationIgnored private let pairedMacStore: PairedMacStore
    @ObservationIgnored private var pairingTask: Task<Void, Never>?

    init(pairedMacStore: PairedMacStore = PairedMacStore()) {
        self.pairedMacStore = pairedMacStore
    }

    func showScanner() {
        step = .scanning
    }

    func showInstructions() {
        cancel()
        step = .instructions
    }

    func handleScannedText(_ text: String) {
        guard case .scanning = step else { return }
        guard let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)), let link = PhonePairingLink(url: url) else {
            step = .failed(.unreadableCode)
            return
        }
        pair(using: link)
    }

    func handleOpenedLink(_ url: URL) {
        guard let link = PhonePairingLink(url: url) else {
            step = .failed(.unreadableCode)
            return
        }
        step = .confirming(link)
    }

    func cancel() {
        pairingTask?.cancel()
        pairingTask = nil
    }

    func pair(using link: PhonePairingLink) {
        cancel()
        step = .connecting(macName: link.macName)
        pairingTask = Task { [weak self] in await self?.runPairing(using: link) }
    }

    private func runPairing(using link: PhonePairingLink) async {
        let channel: SecureMessageChannel
        do {
            channel = try await PairingSession.openChannel(to: link)
        } catch {
            if !Task.isCancelled { step = .failed(.unreachable(macName: link.macName)) }
            return
        }
        defer { channel.close() }
        step = .waitingForApproval(macName: link.macName)
        let request = PhonePairingRequest(
            code: link.code.base64URLEncodedString, deviceName: UIDevice.current.name, push: PushRegistrationStore().registration)
        do {
            let grant = try await PairingSession.requestApproval(over: channel, request: request)
            let pairedMac = PairingSession.pairedMac(from: grant, link: link)
            do {
                try pairedMacStore.save(pairedMac)
            } catch {
                step = .failed(.couldNotSave)
                return
            }
            step = .paired(macName: pairedMac.macName)
            await PushPermissionRequester.requestAndRegister()
            try? await Task.sleep(for: .milliseconds(900))
            onPaired?(pairedMac)
        } catch PairingSessionError.declined {
            step = .failed(.declined(macName: link.macName))
        } catch is TimeLimitExceeded {
            step = .failed(.timedOut(macName: link.macName))
        } catch {
            if !Task.isCancelled { step = .failed(.connectionLost(macName: link.macName)) }
        }
    }
}
