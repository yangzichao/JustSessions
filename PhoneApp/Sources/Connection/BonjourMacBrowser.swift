import Foundation
import JustSessionsPhoneProtocol
import Network

@MainActor
final class BonjourMacBrowser {
    private(set) var resolvedServices: [BonjourResolvedService] = []
    var onMatchesFound: (() -> Void)?
    private let expectedRecordValue: String
    private var browser: NWBrowser?
    private var resolveTask: Task<Void, Never>?

    init(macPublicKey: Data) {
        expectedRecordValue = PhoneAccessConstants.bonjourMacKeyRecordValue(macPublicKey: macPublicKey)
    }

    func start() {
        guard browser == nil else { return }
        let descriptor = NWBrowser.Descriptor.bonjourWithTXTRecord(type: PhoneAccessConstants.bonjourServiceType, domain: nil)
        let browser = NWBrowser(for: descriptor, using: .tcp)
        let expectedRecordValue = expectedRecordValue
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            let endpoints = results.filter { result in
                guard case .bonjour(let record) = result.metadata else { return false }
                return record[PhoneAccessConstants.bonjourMacKeyRecordName] == expectedRecordValue
            }.map(\.endpoint)
            MainActor.assumeIsolated { self?.update(endpoints) }
        }
        browser.start(queue: .main)
        self.browser = browser
    }

    func stop() {
        browser?.cancel()
        browser = nil
        resolveTask?.cancel()
        resolveTask = nil
        resolvedServices = []
    }

    private func update(_ endpoints: [NWEndpoint]) {
        resolveTask?.cancel()
        resolveTask = Task { [weak self] in
            var services: [BonjourResolvedService] = []
            for endpoint in endpoints {
                if let service = await BonjourServiceResolver.resolve(endpoint) { services.append(service) }
            }
            guard let self, !Task.isCancelled else { return }
            let hadServices = !resolvedServices.isEmpty
            resolvedServices = services
            if !hadServices, !services.isEmpty { onMatchesFound?() }
        }
    }
}
