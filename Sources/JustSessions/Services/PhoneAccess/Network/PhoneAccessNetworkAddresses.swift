import Darwin
import Foundation
import SystemConfiguration

enum PhoneAccessNetworkAddresses {
    static func current() -> [PhoneAccessNetworkAddress] {
        PhoneAccessNetworkAddress.phoneReachableOrder(interfaceAddresses(), primaryInterfaceName: primaryInterfaceName())
    }

    private static func primaryInterfaceName() -> String? {
        let globalState = SCDynamicStoreCopyValue(nil, "State:/Network/Global/IPv4" as CFString) as? [String: Any]
        return globalState?["PrimaryInterface"] as? String
    }

    private static func interfaceAddresses() -> [PhoneAccessNetworkAddress] {
        var firstInterface: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&firstInterface) == 0, let firstInterface else { return [] }
        defer { freeifaddrs(firstInterface) }
        var addresses: [PhoneAccessNetworkAddress] = []
        for interface in sequence(first: firstInterface, next: { $0.pointee.ifa_next }) {
            let flags = Int32(interface.pointee.ifa_flags)
            guard flags & IFF_UP != 0, flags & IFF_LOOPBACK == 0,
                let socketAddress = interface.pointee.ifa_addr, socketAddress.pointee.sa_family == UInt8(AF_INET)
            else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard
                getnameinfo(socketAddress, socklen_t(socketAddress.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
                    == 0
            else { continue }
            let address = PhoneAccessNetworkAddress(
                address: String(decoding: host.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self),
                interfaceName: String(cString: interface.pointee.ifa_name)
            )
            if !address.isLinkLocal, !addresses.contains(address) { addresses.append(address) }
        }
        return addresses
    }
}
