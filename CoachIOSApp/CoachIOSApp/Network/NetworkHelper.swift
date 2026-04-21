import Foundation
import SystemConfiguration.CaptiveNetwork

struct NetworkInfo {
    let ssid: String
    let prefixes: [String]            // e.g. ["192.168.43", "192.168.4"]
    let broadcastAddresses: [String]  // e.g. ["192.168.43.255", "192.168.4.255"]
    let isHotspot: Bool
}

/// Auto-detects WiFi / hotspot subnet prefixes so the coach never needs to
/// know about subnets. Always seeds the ESP32 AP-mode default `192.168.4`.
enum NetworkHelper {
    static func detectNetwork() -> NetworkInfo {
        var prefixes = Set<String>()
        var broadcasts = Set<String>()

        enumerateIPv4Interfaces { name, ip, netmask in
            let nLower = name.lowercased()
            // en0 = Wi-Fi, bridge100 = iOS Personal Hotspot, pdp_ip* = cellular
            guard nLower == "en0" || nLower.hasPrefix("bridge")
                    || nLower.hasPrefix("en") else { return }
            if let prefix = subnetPrefix(ip: ip, netmask: netmask) {
                prefixes.insert(prefix)
                broadcasts.insert("\(prefix).255")
            }
        }

        // Always include the ESP32 AP-mode default
        prefixes.insert("192.168.4")
        broadcasts.insert("192.168.4.255")

        let ssid = currentSSID() ?? "Wi-Fi"
        let isHotspot = prefixes.contains { $0.hasPrefix("192.168.43") }
            || prefixes.contains { $0.hasPrefix("172.20.10") }

        return NetworkInfo(ssid: ssid,
                           prefixes: Array(prefixes).sorted(),
                           broadcastAddresses: Array(broadcasts),
                           isHotspot: isHotspot)
    }

    // MARK: - helpers

    private static func subnetPrefix(ip: String, netmask: String) -> String? {
        let ipParts = ip.split(separator: ".").compactMap { UInt8($0) }
        let maskParts = netmask.split(separator: ".").compactMap { UInt8($0) }
        guard ipParts.count == 4, maskParts.count == 4 else { return nil }
        // /24 or tighter → take first three octets; wider → still first three
        let a = ipParts[0] & maskParts[0]
        let b = ipParts[1] & maskParts[1]
        let c = ipParts[2] & maskParts[2]
        return "\(a).\(b).\(c)"
    }

    private static func enumerateIPv4Interfaces(
        _ visit: (_ name: String, _ ip: String, _ netmask: String) -> Void
    ) {
        var ifap: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifap) == 0, let first = ifap else { return }
        defer { freeifaddrs(ifap) }
        for p in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let flags = Int32(p.pointee.ifa_flags)
            guard (flags & IFF_UP) != 0,
                  (flags & IFF_LOOPBACK) == 0 else { continue }
            guard p.pointee.ifa_addr.pointee.sa_family == UInt8(AF_INET)
                else { continue }
            let name = String(cString: p.pointee.ifa_name)
            let ip = sockaddrToString(p.pointee.ifa_addr)
            let mask = p.pointee.ifa_netmask.map(sockaddrToString) ?? ""
            if !ip.isEmpty { visit(name, ip, mask) }
        }
    }

    private static func sockaddrToString(
        _ addr: UnsafeMutablePointer<sockaddr>
    ) -> String {
        var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        let r = getnameinfo(addr,
                            socklen_t(addr.pointee.sa_len),
                            &host, socklen_t(host.count),
                            nil, 0, NI_NUMERICHOST)
        return r == 0 ? String(cString: host) : ""
    }

    private static func currentSSID() -> String? {
        // Requires "Access WiFi Information" capability (entitlements)
        guard let ifs = CNCopySupportedInterfaces() as? [String] else {
            return nil
        }
        for i in ifs {
            if let info = CNCopyCurrentNetworkInfo(i as CFString)
                as? [String: Any],
               let ssid = info[kCNNetworkInfoKeySSID as String] as? String,
               !ssid.isEmpty {
                return ssid
            }
        }
        return nil
    }
}
