import Testing

@testable import JustSessions

struct ConnectionRouteTests {
    @Test(arguments: [
        "100.64.0.1", "100.101.102.103", "100.127.255.254", "fd7a:115c:a1e0::1", "studio.tail1234.ts.net", "Studio.Tail1234.TS.NET",
    ])
    func tailscaleAddressesAndNamesAreTailscale(host: String) {
        #expect(ConnectionRoute.classify(host: host) == .tailscale)
    }

    @Test(arguments: ["192.168.1.20", "10.0.0.5", "172.16.4.2", "172.31.0.1", "169.254.3.3", "127.0.0.1", "studio.local", "fe80::1"])
    func privateAddressesAreTheLocalNetwork(host: String) {
        #expect(ConnectionRoute.classify(host: host) == .localNetwork)
    }

    @Test(arguments: ["100.128.0.1", "100.63.255.255", "172.32.0.1", "8.8.8.8", "mac.example.com", "vpn-host"])
    func otherHostsKeepTheirName(host: String) {
        #expect(ConnectionRoute.classify(host: host) == .otherHost(host))
    }
}
