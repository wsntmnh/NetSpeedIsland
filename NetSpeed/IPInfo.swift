import Foundation
import Combine
import Darwin

/// 本机 IP + 公网 IP（Cloudflare meta，失败回落 ipinfo）
@MainActor
final class IPInfo: ObservableObject {
    static let shared = IPInfo()

    @Published var localIP = "—"
    @Published var localKind = ""
    @Published var macText = "—"
    @Published var macKind = ""
    @Published var publicIP = "—"
    @Published var publicPlace = ""
    @Published var loading = false
    @Published var message = ""
    @Published var updatedAt: Date?

    private var inFlight = false
    private(set) var allLocal: [(iface: String, ip: String)] = []

    func refresh() async {
        guard !inFlight else { return }
        inFlight = true
        loading = true
        message = ""
        defer {
            inFlight = false
            loading = false
        }

        let locals = IPToolkit.localIPv4()
        allLocal = locals

        if let wifi = locals.first(where: { $0.iface.hasPrefix("en") }) {
            localIP = wifi.ip
            localKind = "Wi‑Fi"
        } else if let cell = locals.first(where: { $0.iface.hasPrefix("pdp_ip") }) {
            localIP = cell.ip
            localKind = "蜂窝数据"
        } else if let other = locals.first {
            localIP = other.ip
            localKind = other.iface
        } else {
            localIP = "—"
            localKind = "无网络"
        }

        if let mac = IPToolkit.macAddresses().first(where: { $0.iface.hasPrefix("en") }) {
            macText = mac.mac
            macKind = "Wi‑Fi 网卡 en0"
        } else if let mac = IPToolkit.macAddresses().first {
            macText = mac.mac
            macKind = mac.iface
        } else {
            macText = "—"
            macKind = "读不到（iOS 已限制）"
        }

        do {
            let meta = try await fetchCloudflare()
            publicIP = meta.clientIp ?? "—"
            let pieces = [meta.city, meta.country].compactMap { $0 }.filter { !$0.isEmpty }
            var place = pieces.joined(separator: " · ")
            if let org = meta.asOrganization, !org.isEmpty {
                place = place.isEmpty ? org : place + " · " + org
            }
            publicPlace = place
            updatedAt = Date()
        } catch {
            if let ip = try? await fetchIPify() {
                publicIP = ip
                publicPlace = "归属未知"
                updatedAt = Date()
            } else {
                publicIP = "—"
                publicPlace = "查不到公网 IP（可能被网络拦截）"
                message = "公网 IP 查询失败"
            }
        }
    }

    // MARK: - 公网接口

    private struct CloudflareMeta: Decodable {
        let clientIp: String?
        let city: String?
        let country: String?
        let asOrganization: String?
    }

    private func fetchCloudflare() async throws -> CloudflareMeta {
        var request = URLRequest(url: URL(string: "https://speed.cloudflare.com/meta")!)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.timeoutInterval = 10
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(CloudflareMeta.self, from: data)
    }

    private struct IPifyAnswer: Decodable {
        let ip: String
    }

    private func fetchIPify() async throws -> String {
        var request = URLRequest(url: URL(string: "https://api.ipify.org?format=json")!)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.timeoutInterval = 10
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(IPifyAnswer.self, from: data).ip
    }
}

enum IPToolkit {
    /// 遍历所有 IPv4 地址（排除回环与 0.0.0.0）
    static func localIPv4() -> [(iface: String, ip: String)] {
        var results: [(iface: String, ip: String)] = []
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0, let first = head else { return [] }
        var cursor = first
        while true {
            let entry = cursor.pointee
            if let address = entry.ifa_addr, address.pointee.sa_family == UInt8(AF_INET) {
                let name = String(cString: entry.ifa_name)
                if !name.hasPrefix("lo") {
                    var host = [CChar](repeating: 0, count: 64)
                    let ok = getnameinfo(address,
                                         socklen_t(address.pointee.sa_len),
                                         &host,
                                         socklen_t(host.count),
                                         nil, 0,
                                         NI_NUMERICHOST)
                    if ok == 0 {
                        let ip = String(cString: host)
                        if ip != "0.0.0.0" {
                            results.append((iface: name, ip: ip))
                        }
                    }
                }
            }
            guard let next = entry.ifa_next else { break }
            cursor = next
        }
        freeifaddrs(head)
        return results
    }

    /// 读 AF_LINK 里的链路层地址（en0 的 MAC）。iOS 若已抹成 02:00:00:00:00:00 会原样返回，由界面标注
    static func macAddresses() -> [(iface: String, mac: String)] {
        var results: [(iface: String, mac: String)] = []
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0, let first = head else { return [] }
        var cursor = first
        while true {
            let entry = cursor.pointee
            if let address = entry.ifa_addr, address.pointee.sa_family == UInt8(AF_LINK) {
                let name = String(cString: entry.ifa_name)
                let skip = name.hasPrefix("lo") || name.hasPrefix("awdl") || name.hasPrefix("llw") || name.hasPrefix("utun") || name.hasPrefix("gif") || name.hasPrefix("stf")
                if !skip {
                    let dl = address.withMemoryRebound(to: sockaddr_dl.self, capacity: 1) { $0.pointee }
                    let nlen = Int(dl.sdl_nlen)
                    let alen = Int(dl.sdl_alen)
                    if alen == 6 && nlen + alen <= 12 {
                        let bytes = withUnsafeBytes(of: dl.sdl_data) { Array($0) }
                        let mac = (0..<6).map { String(format: "%02X", UInt8(bitPattern: bytes[nlen + $0])) }.joined(separator: ":")
                        if mac != "00:00:00:00:00:00" {
                            results.append((iface: name, mac: mac))
                        }
                    }
                }
            }
            guard let next = entry.ifa_next else { break }
            cursor = next
        }
        freeifaddrs(head)
        return results
    }
}
