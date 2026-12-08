struct PhoneAccessNetworkAddress: Equatable, Sendable {
    let address: String
    let interfaceName: String

    var isTailscale: Bool {
        let octets = address.split(separator: ".").compactMap { UInt8($0) }
        return octets.count == 4 && octets[0] == 100 && (64...127).contains(octets[1])
    }

    var isLinkLocal: Bool { address.hasPrefix("169.254.") }

    var isVirtualMachineBridge: Bool { interfaceName.hasPrefix("bridge") }

    static func phoneReachableOrder(
        _ addresses: [PhoneAccessNetworkAddress], primaryInterfaceName: String?
    ) -> [PhoneAccessNetworkAddress] {
        func rank(_ address: PhoneAccessNetworkAddress) -> Int {
            if address.interfaceName == primaryInterfaceName, !address.isTailscale { return 0 }
            if address.isVirtualMachineBridge { return 3 }
            return address.isTailscale ? 2 : 1
        }
        return addresses.enumerated()
            .sorted { first, second in
                let firstRank = rank(first.element)
                let secondRank = rank(second.element)
                if firstRank != secondRank { return firstRank < secondRank }
                if first.element.interfaceName != second.element.interfaceName {
                    return first.element.interfaceName < second.element.interfaceName
                }
                return first.offset < second.offset
            }
            .map(\.element)
    }
}
