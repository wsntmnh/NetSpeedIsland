import Foundation
import Combine

/// 多线程吞吐 + 延迟测速。下载走 Cloudflare 的按字节接口，失败时回落国内镜像。
@MainActor
final class SpeedTester: ObservableObject {

    static let shared = SpeedTester()

    enum Phase: Equatable {
        case idle
        case ping
        case download
        case upload
        case done
        case failed(String)

        var text: String {
            switch self {
            case .idle: return "开始测速"
            case .ping: return "测延迟…"
            case .download: return "测下载…"
            case .upload: return "测上传…"
            case .done: return "重新测速"
            case .failed: return "重试"
            }
        }
    }

    @Published var phase: Phase = .idle
    @Published var progress: Double = 0
    @Published var currentMbps: Double = 0
    @Published var pingMs: Double = 0
    @Published var jitterMs: Double = 0
    @Published var downMbps: Double = 0
    @Published var upMbps: Double = 0
    @Published var note = ""
    @Published var finishedAt: Date?

    var running: Bool {
        switch phase {
        case .ping, .download, .upload: return true
        default: return false
        }
    }

    private let cfDown = URL(string: "https://speed.cloudflare.com/__down?bytes=50000000")!
    private let cfUp = URL(string: "https://speed.cloudflare.com/__up")!

    /// 国内回落源（清华镜像的 ISO，支持 Range，单文件够大）
    private let fallbackDown = URL(string: "https://mirrors.tuna.tsinghua.edu.cn/ubuntu-releases/24.04/ubuntu-24.04.3-live-server-amd64.iso")!

    func run() async {
        guard !running else { return }
        downMbps = 0
        upMbps = 0
        pingMs = 0
        jitterMs = 0
        currentMbps = 0
        progress = 0
        note = ""
        finishedAt = nil

        phase = .ping
        let pings = await measurePing()
        if pings.isEmpty {
            phase = .failed("网络不通，换个网络再试")
            return
        }
        pingMs = pings.reduce(0, +) / Double(pings.count)
        jitterMs = (pings.max() ?? 0) - (pings.min() ?? 0)
        progress = 0.1

        phase = .download
        var mbps = await measureDownload(url: cfDown, seconds: 5, streams: 4)
        if mbps < 0.3 {
            note = "Cloudflare 太慢，改用国内镜像"
            mbps = await measureDownload(url: fallbackDown, seconds: 6, streams: 4)
        }
        downMbps = mbps
        progress = 0.6

        if mbps <= 0.05 {
            phase = .failed("下载测不出速度，可能是网络限制")
            return
        }

        phase = .upload
        upMbps = await measureUpload(seconds: 6, streams: 4, chunk: 6 * 1024 * 1024)
        progress = 1

        phase = .done
        finishedAt = Date()
        if upMbps <= 0.05 {
            note = "上传没测出来（部分网络禁止外传大包）"
        }
    }

    func reset() {
        phase = .idle
        progress = 0
        currentMbps = 0
    }

    // MARK: - 延迟

    private func measurePing() async -> [Double] {
        var values: [Double] = []
        let url = URL(string: "https://speed.cloudflare.com/__down?bytes=0")!
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 8
        for _ in 0..<5 {
            let start = Date()
            do {
                _ = try await URLSession.shared.data(for: request)
                values.append(Date().timeIntervalSince(start) * 1000)
            } catch {
                continue
            }
        }
        return values
    }

    // MARK: - 下载

    private func measureDownload(url: URL, seconds: Double, streams: Int) async -> Double {
        let counter = DownloadCounter()
        let config = URLSessionConfiguration.ephemeral
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.timeoutIntervalForRequest = 15
        config.httpMaximumConnectionsPerHost = streams
        let session = URLSession(configuration: config, delegate: counter, delegateQueue: nil)

        var tasks: [URLSessionDownloadTask] = []
        for _ in 0..<streams {
            var request = URLRequest(url: url)
            request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            let task = session.downloadTask(with: request)
            task.resume()
            tasks.append(task)
        }

        let start = Date()
        var elapsed: Double = 0
        while elapsed < seconds && counter.bytes < 400 * 1024 * 1024 {
            try? await Task.sleep(nanoseconds: 300_000_000)
            elapsed = Date().timeIntervalSince(start)
            let rate = Double(counter.bytes) * 8 / max(elapsed, 0.3) / 1_000_000
            currentMbps = rate
        }

        tasks.forEach { $0.cancel() }
        session.invalidateAndCancel()
        elapsed = max(elapsed, 0.3)
        return Double(counter.bytes) * 8 / elapsed / 1_000_000
    }

    // MARK: - 上传

    private func measureUpload(seconds: Double, streams: Int, chunk: Int) async -> Double {
        let counter = UploadCounter()
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 20
        let session = URLSession(configuration: config, delegate: counter, delegateQueue: nil)

        let body = Data(repeating: 0x5A, count: chunk)
        var tasks: [URLSessionUploadTask] = []
        for _ in 0..<streams {
            var request = URLRequest(url: cfUp)
            request.httpMethod = "POST"
            request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
            let task = session.uploadTask(with: request, from: body)
            task.resume()
            tasks.append(task)
        }

        let expected = Int64(chunk * streams)
        let start = Date()
        var elapsed: Double = 0
        while elapsed < seconds && counter.bytes < expected {
            try? await Task.sleep(nanoseconds: 300_000_000)
            elapsed = Date().timeIntervalSince(start)
            let rate = Double(counter.bytes) * 8 / max(elapsed, 0.3) / 1_000_000
            if rate > currentMbps || counter.bytes == expected { currentMbps = rate }
        }

        tasks.forEach { $0.cancel() }
        session.invalidateAndCancel()
        elapsed = max(elapsed, 0.3)
        return Double(counter.bytes) * 8 / elapsed / 1_000_000
    }
}

// MARK: - 字节计数（在后台队列累加，主线程读取）

private final class DownloadCounter: NSObject, URLSessionDownloadDelegate {
    private let lock = NSLock()
    private var total: Int64 = 0

    var bytes: Int64 {
        lock.lock()
        defer { lock.unlock() }
        return total
    }

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        lock.lock()
        total += bytesWritten
        lock.unlock()
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        try? FileManager.default.removeItem(at: location)
    }
}

private final class UploadCounter: NSObject, URLSessionTaskDelegate {
    private let lock = NSLock()
    private var totals: [Int: Int64] = [:]
    private var sum: Int64 = 0

    var bytes: Int64 {
        lock.lock()
        defer { lock.unlock() }
        return sum
    }

    func urlSession(_ session: URLSession,
                    task: URLSessionTask,
                    didSendBodyData bytesSent: Int64,
                    totalBytesSent: Int64,
                    totalBytesExpectedToSend: Int64) {
        lock.lock()
        let previous = totals[task.taskIdentifier] ?? 0
        if totalBytesSent > previous {
            sum += totalBytesSent - previous
            totals[task.taskIdentifier] = totalBytesSent
        }
        lock.unlock()
    }
}
