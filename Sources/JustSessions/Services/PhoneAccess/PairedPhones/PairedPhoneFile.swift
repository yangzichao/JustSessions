import Foundation
import JustSessionsPhoneProtocol

struct PairedPhoneFile: Sendable {
    let url: URL

    func load() -> [PairedPhone] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? PhoneProtocolCoding.makeDecoder().decode([PairedPhone].self, from: data)) ?? []
    }

    func save(_ phones: [PairedPhone]) throws {
        try OwnerOnlyFile.write(try PhoneProtocolCoding.makeEncoder().encode(phones), to: url)
    }
}
