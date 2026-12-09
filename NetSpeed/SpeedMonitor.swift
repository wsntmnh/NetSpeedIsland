import Foundation
import SwiftUI
import ActivityKit
import AVFoundation
import Darwin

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
    @Published var pushCount = 0
    @Published var pushAgoText = "尚未同步"

    private var timer: Timer?
    private var activity: Activity<SpeedAttributes>?
    private var lastDown: UInt64 = 0
    private var lastUp: UInt64 = 0
    private var lastDate = Date()
    private var player: AVAudioPlayer?
    private var lastIslandPush = Date.distantPast
    private var lastPushDate: Date?

    private init() {}

    // MARK: 开始 / 停止

    func start() {
        guard !running else { return }
        message = ""
        let sample = NetCounters.read()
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
        let sample = NetCounters.read()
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

        if let last = lastPushDate {
            pushAgoText = String(format: "%.0f 秒前", now.timeIntervalSince(last))
        }

        // 2 秒同步一次累计与会话数据；岛上的速率数字由扩展自己每秒刷新
        if now.timeIntervalSince(lastIslandPush) >= 2.0 {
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
                content: ActivityContent(state: state, staleDate: Date().addingTimeInterval(30)),
                pushType: nil
            )
            islandReady = true
            pushCount += 1
        } catch {
            islandReady = false
            message = "灵动岛起不来：\(error.localizedDescription)"
        }
    }

    private func pushIsland(downRate: Double, upRate: Double) {
        guard let activity = activity else { return }
        pushCount += 1
        lastPushDate = Date()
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
            await activity.update(ActivityContent(state: state, staleDate: Date().addingTimeInterval(30)))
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
