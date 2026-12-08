import Foundation

struct PairedMacStore: Sendable {
    private static let account = "paired-mac"
    private static let accessGroupInfoKey = "JustSessionsKeychainAccessGroup"

    private let keychain: KeychainItemStore

    init(keychain: KeychainItemStore = KeychainItemStore(service: "dev.zichaoyang.justsessions.phone", accessGroup: Self.sharedAccessGroup))
    {
        self.keychain = keychain
    }

    static var sharedAccessGroup: String? {
        guard let group = Bundle.main.object(forInfoDictionaryKey: accessGroupInfoKey) as? String, !group.hasPrefix("$(") else {
            return nil
        }
        return group
    }

    func load() -> PairedMac? {
        guard let data = try? keychain.read(account: Self.account) else { return nil }
        return try? JSONDecoder().decode(PairedMac.self, from: data)
    }

    func save(_ pairedMac: PairedMac) throws {
        try keychain.write(try JSONEncoder().encode(pairedMac), account: Self.account)
    }

    func remove() throws {
        try keychain.delete(account: Self.account)
    }
}
