import Foundation
import SwiftUI
import ActivityKit
import AVFoundation
import Darwin

/// 读取各网卡累计字节数。en* 是 Wi‑Fi/蜂窝主接口，pdp_ip* 是蜂窝数据。
func readInterfaceBytes() -> (down: UInt64, up: UInt64) {
    var down: UInt64 = 0
    var up: UInt64 = 0
    var head: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&head) == 0, let first = head else { return (0, 0) }
    var cursor = first
    while true {
        let entry = cursor.pointee
        if let address = entry.ifa_addr, address.pointee.sa_family == UInt8(AF_LINK), let raw = entry.ifa_data {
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

enum NetFormat {
    static func rate(_ bytesPerSecond: Double) -> String {
        if bytesPerSecond < 1024 { return String(format: "%.0f B/s", bytesPerSecond) }
        let kb = bytesPerSecond / 1024
        if kb < 1024 { return String(format: "%.0f KB/s", kb) }
        let mb = kb / 1024
        if mb < 1024 { return String(format: mb < 10 ? "%.2f MB/s" : "%.1f MB/s", mb) }
        return String(format: "%.2f GB/s", mb / 1024)
    }

    /// 灵动岛里的紧凑写法：去掉单位后半截，省宽度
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

@MainActor
final class SpeedMonitor: ObservableObject {
    static let shared = SpeedMonitor()

    @Published var downText = "0 B/s"
    @Published var upText = "0 B/s"
    @Published var sessionDown: UInt64 = 0
    @Published var sessionUp: UInt64 = 0
    @Published var running = false
    @Published var message = ""
    @Published var islandReady = false

    private var timer: Timer?
    private var activity: Activity<SpeedAttributes>?
    private var lastDown: UInt64 = 0
    private var lastUp: UInt64 = 0
    private var lastDate = Date()
    private var player: AVAudioPlayer?
    private var lastIslandPush = Date.distantPast

    private init() {}

    // MARK: 开始 / 停止

    func start() {
        guard !running else { return }
        message = ""
        let sample = readInterfaceBytes()
        lastDown = sample.down
        lastUp = sample.up
        lastDate = Date()
        sessionDown = 0
        sessionUp = 0
        running = true

        startKeepAlive()
        startActivity()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        tick()
    }

    func stop() {
        running = false
        timer?.invalidate()
        timer = nil
        stopKeepAlive()
        endActivity()
        downText = "0 B/s"
        upText = "0 B/s"
    }

    // MARK: 采样

    private func tick() {
        let sample = readInterfaceBytes()
        let now = Date()
        let elapsed = max(0.2, now.timeIntervalSince(lastDate))

        let deltaDown = sample.down >= lastDown ? sample.down - lastDown : 0
        let deltaUp = sample.up >= lastUp ? sample.up - lastUp : 0

        lastDown = sample.down
        lastUp = sample.up
        lastDate = now

        sessionDown += deltaDown
        sessionUp += deltaUp

        let downRate = Double(deltaDown) / elapsed
        let upRate = Double(deltaUp) / elapsed
        downText = NetFormat.rate(downRate)
        upText = NetFormat.rate(upRate)

        // Live Activity 不用每秒都推，1.5 秒一次就够顺，太密系统会节流
        if now.timeIntervalSince(lastIslandPush) >= 1.5 {
            lastIslandPush = now
            pushIsland(downRate: downRate, upRate: upRate)
        }
    }

    // MARK: 灵动岛

    private func startActivity() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            islandReady = false
            message = "实时活动被关了：设置 → 通知 → 本应用 → 打开「实时活动」"
            return
        }
        if activity != nil { return }
        let attributes = SpeedAttributes(startedAt: Date())
        let state = SpeedAttributes.ContentState(
            downText: downText,
            upText: upText,
            downCompact: NetFormat.compact(0),
            upCompact: NetFormat.compact(0),
            sessionDownText: NetFormat.total(sessionDown),
            sessionUpText: NetFormat.total(sessionUp),
            updatedAt: Date()
        )
        do {
            activity = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, stalenessDate: Date().addingTimeInterval(30)),
                pushType: nil
            )
            islandReady = true
        } catch {
            islandReady = false
            message = "灵动岛起不来：\(error.localizedDescription)"
        }
    }

    private func pushIsland(downRate: Double, upRate: Double) {
        guard let activity = activity else { return }
        let state = SpeedAttributes.ContentState(
            downText: downText,
            upText: upText,
            downCompact: NetFormat.compact(downRate),
            upCompact: NetFormat.compact(upRate),
            sessionDownText: NetFormat.total(sessionDown),
            sessionUpText: NetFormat.total(sessionUp),
            updatedAt: Date()
        )
        Task {
            await activity.update(ActivityContent(state: state, stalenessDate: Date().addingTimeInterval(30)))
        }
    }

    private func endActivity() {
        guard let activity = activity else { return }
        self.activity = nil
        islandReady = false
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    // MARK: 后台保活（静默音频）

    private func startKeepAlive() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            guard let url = Self.silenceFile() else { return }
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.volume = 0.02
            player.play()
            self.player = player
        } catch {
            message = "保活失败，退到后台可能会停：\(error.localizedDescription)"
        }
    }

    private func stopKeepAlive() {
        player?.stop()
        player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    private static func silenceFile() -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("netspeed-silence.wav")
        if FileManager.default.fileExists(atPath: url.path) { return url }
        let rate = 8000
        let frames = rate
        var data = Data()
        func le32(_ value: UInt32) { data.append(contentsOf: [UInt8(value & 0xFF), UInt8((value >> 8) & 0xFF), UInt8((value >> 16) & 0xFF), UInt8((value >> 24) & 0xFF)]) }
        func le16(_ value: UInt16) { data.append(contentsOf: [UInt8(value & 0xFF), UInt8((value >> 8) & 0xFF)]) }
        data.append(contentsOf: [0x52, 0x49, 0x46, 0x46])
        le32(UInt32(36 + frames * 2))
        data.append(contentsOf: [0x57, 0x41, 0x56, 0x45])
        data.append(contentsOf: [0x66, 0x6D, 0x74, 0x20])
        le32(16)
        le16(1)
        le16(1)
        le32(UInt32(rate))
        le32(UInt32(rate * 2))
        le16(2)
        le16(16)
        data.append(contentsOf: [0x64, 0x61, 0x74, 0x61])
        le32(UInt32(frames * 2))
        data.append(Data(repeating: 0, count: frames * 2))
        do {
            try data.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}
