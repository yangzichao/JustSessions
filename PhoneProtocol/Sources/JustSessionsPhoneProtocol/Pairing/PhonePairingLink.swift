import Foundation

public struct PhonePairingLink: Equatable, Sendable {
    public static let scheme = "justsessions"
    public static let host = "pair"

    public let macName: String
    public let port: UInt16
    public let addresses: [String]
    public let macPublicKey: Data
    public let code: Data

    public init(macName: String, port: UInt16, addresses: [String], macPublicKey: Data, code: Data) {
        self.macName = macName
        self.port = port
        self.addresses = addresses
        self.macPublicKey = macPublicKey
        self.code = code
    }

    public var url: URL {
        var components = URLComponents()
        components.scheme = Self.scheme
        components.host = Self.host
        components.queryItems = [
            URLQueryItem(name: "v", value: String(PhoneAccessConstants.protocolVersion)),
            URLQueryItem(name: "mac", value: macName),
            URLQueryItem(name: "port", value: String(port)),
            URLQueryItem(name: "addrs", value: addresses.joined(separator: ",")),
            URLQueryItem(name: "pk", value: macPublicKey.base64URLEncodedString),
            URLQueryItem(name: "code", value: code.base64URLEncodedString),
        ]
        return components.url!
    }

    public init?(url: URL) {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
            components.scheme == Self.scheme, components.host == Self.host
        else { return nil }
        let values = Dictionary((components.queryItems ?? []).map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { first, _ in first })
        guard values["v"] == String(PhoneAccessConstants.protocolVersion),
            let macName = values["mac"], !macName.isEmpty,
            let port = values["port"].flatMap(UInt16.init),
            let macPublicKey = values["pk"].flatMap(Data.init(base64URLEncoded:)), macPublicKey.count == 32,
            let code = values["code"].flatMap(Data.init(base64URLEncoded:)), code.count == 16
        else { return nil }
        let addresses = (values["addrs"] ?? "").split(separator: ",").map(String.init).filter { !$0.isEmpty }
        guard !addresses.isEmpty else { return nil }
        self.init(macName: macName, port: port, addresses: addresses, macPublicKey: macPublicKey, code: code)
    }
}
