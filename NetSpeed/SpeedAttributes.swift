import Foundation
import ActivityKit
import Darwin

/// Live Activity 的数据契约。App 与 Widget 扩展共用同一份定义。
struct SpeedAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var downText: String
        var upText: String
        var downCompact: String
        var upCompact: String
        var sessionDownText: String
        var sessionUpText: String
        var updatedAt: Date
    }

    var startedAt: Date
}

// MARK: - 速率格式化（App 与扩展共用）

enum NetFormat {
    static func rate(_ bytesPerSecond: Double) -> String {
        if bytesPerSecond < 1024 { return String(format: "%.0f B/s", bytesPerSecond) }
        let kb = bytesPerSecond / 1024
        if kb < 1024 { return String(format: "%.0f KB/s", kb) }
        let mb = kb / 1024
        if mb < 1024 { return String(format: mb < 10 ? "%.2f MB/s" : "%.1f MB/s", mb) }
        return String(format: "%.2f GB/s", mb / 1024)
    }

    /// 灵动岛紧凑态的压缩写法
    static func compact(_ bytesPerSecond: Double) -> String {
        if bytesPerSecond < 1024 { return "0K" }
        let kb = bytesPerSecond / 1024
        if kb < 1000 { return String(format: "%.0fK", kb) }
        let mb = kb / 1024
        if mb < 1000 { return String(format: mb < 10 ? "%.1fM" : "%.0fM", mb) }
        return String(format: "%.1fG", mb / 1024)
    }

    static func total(_ bytes: UInt64) -> String {
        let value = Double(bytes)
        if value < 1024 * 1024 { return String(format: "%.1f KB", value / 1024) }
        if value < 1024 * 1024 * 1024 { return String(format: "%.1f MB", value / 1024 / 1024) }
        return String(format: "%.2f GB", value / 1024 / 1024 / 1024)
    }
}

// MARK: - 网卡累计字节

enum NetCounters {
    /// 累计所有 en*（Wi‑Fi/主接口）与 pdp_ip*（蜂窝）的收发字节
    static func read() -> (down: UInt64, up: UInt64) {
        var down: UInt64 = 0
        var up: UInt64 = 0
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0, let first = head else { return (0, 0) }
        var cursor = first
        while true {
            let entry = cursor.pointee
            if let address = entry.ifa_addr,
               address.pointee.sa_family == UInt8(AF_LINK),
               let raw = entry.ifa_data {
                let name = String(cString: entry.ifa_name)
                if name.hasPrefix("en") || name.hasPrefix("pdp_ip") {
                    let stats = raw.assumingMemoryBound(to: if_data.self).pointee
                    down += UInt64(stats.ifi_ibytes)
                    up += UInt64(stats.ifi_obytes)
                }
            }
            guard let next = entry.ifa_next else { break }
            cursor = next
        }
        freeifaddrs(head)
        return (down, up)
    }
}

// MARK: - 扩展侧自采样（不依赖 App 推送，保证灵动岛每秒都能动）

final class LiveSampler {
    static let shared = LiveSampler()

    struct Sample: Equatable {
        var down: Double
        var up: Double
        var sessionDown: UInt64
        var sessionUp: UInt64
    }

    private let lock = NSLock()
    private var lastDown: UInt64 = 0
    private var lastUp: UInt64 = 0
    private var lastDate = Date()
    private var hasBaseline = false
    private var sessionDown: UInt64 = 0
    private var sessionUp: UInt64 = 0
    private var cache = Sample(down: 0, up: 0, sessionDown: 0, sessionUp: 0)
    private var cacheDate = Date.distantPast

    /// 同一秒内多个区域共用一次采样，避免重复差分把速率算碎
    func current() -> Sample {
        lock.lock()
        defer { lock.unlock() }
        let now = Date()
        if now.timeIntervalSince(cacheDate) < 0.75 { return cache }

        let raw = NetCounters.read()
        if !hasBaseline {
            lastDown = raw.down
            lastUp = raw.up
            lastDate = now
            hasBaseline = true
            cache = Sample(down: 0, up: 0, sessionDown: 0, sessionUp: 0)
            cacheDate = now
            return cache
        }

        let elapsed = max(0.25, now.timeIntervalSince(lastDate))
        let deltaDown = raw.down >= lastDown ? raw.down - lastDown : 0
        let deltaUp = raw.up >= lastUp ? raw.up - lastUp : 0
        lastDown = raw.down
        lastUp = raw.up
        lastDate = now
        sessionDown += deltaDown
        sessionUp += deltaUp
        cache = Sample(down: Double(deltaDown) / elapsed,
                       up: Double(deltaUp) / elapsed,
                       sessionDown: sessionDown,
                       sessionUp: sessionUp)
        cacheDate = now
        return cache
    }
}
