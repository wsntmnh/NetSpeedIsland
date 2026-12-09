import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var monitor = SpeedMonitor.shared
    @StateObject private var tester = SpeedTester.shared
    @StateObject private var ipInfo = IPInfo.shared

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x0B1512), Color(hex: 0x123A32)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    header

                    VStack(spacing: 14) {
                        speedRow(icon: "arrow.down", title: "下载", value: monitor.downText, tint: Color(hex: 0x4ADE80))
                        speedRow(icon: "arrow.up", title: "上传", value: monitor.upText, tint: Color(hex: 0x60A5FA))
                    }
                    .padding(20)
                    .background(.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    HStack(spacing: 16) {
                        totalBox(title: "本次下载", value: NetFormat.total(monitor.sessionDown))
                        totalBox(title: "本次上传", value: NetFormat.total(monitor.sessionUp))
                    }

                    Button {
                        monitor.running ? monitor.stop() : monitor.start()
                    } label: {
                        Text(monitor.running ? "停止显示" : "在灵动岛显示网速")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(monitor.running ? Color(hex: 0xB5443C) : Color(hex: 0x0F766E))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    if !monitor.message.isEmpty {
                        Text(monitor.message)
                            .font(.system(size: 12))
                            .foregroundStyle(Color(hex: 0xF0B37A))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    speedTestCard

                    networkInfoCard

                    notes

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text("网速岛")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.white)
            Text(monitor.running ? "已同步 \(monitor.pushCount) 次 · \(monitor.pushAgoText)" : "点下面的按钮，网速会挂到灵动岛上")
                .font(.system(size: 12.5))
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(.top, 8)
    }

    private func speedRow(icon: String, title: String, value: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background(tint.opacity(0.15))
                .clipShape(Circle())
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.7))
            Spacer()
            Text(value)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
        }
    }

    private func totalBox(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11.5))
                .foregroundStyle(.white.opacity(0.55))
            Text(value)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - 测速

    private var speedTestCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("网络测速")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                if tester.running {
                    Text("\(Int(tester.progress * 100))%")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(Color(hex: 0x4ADE80))
                } else if let finishedAt = tester.finishedAt {
                    Text(finishedAt.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }

            HStack(spacing: 10) {
                metric(title: "延迟", main: latencyText, secondary: jitterText, tint: Color(hex: 0xE0B15A))
                metric(title: "下载", main: downText, secondary: mbPerSecond(tester.downMbps), tint: Color(hex: 0x4ADE80))
                metric(title: "上传", main: upText, secondary: mbPerSecond(tester.upMbps), tint: Color(hex: 0x60A5FA))
            }

            if tester.running {
                VStack(spacing: 6) {
                    ProgressView(value: tester.progress)
                        .tint(Color(hex: 0x4ADE80))
                    Text("\(tester.phase.text)\(tester.currentMbps > 0 ? "  ·  \(mbpsText(tester.currentMbps))" : "")")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }

            Button {
                guard !tester.running else { return }
                Task { await tester.run() }
            } label: {
                Text(tester.phase.text)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(tester.running ? Color(hex: 0x2A4A44) : Color(hex: 0x155E56))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .disabled(tester.running)

            if !tester.note.isEmpty {
                Text(tester.note)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Color(hex: 0xF0B37A))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func metric(title: String, main: String, secondary: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))
            Text(main)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(secondary)
                .font(.system(size: 10.5))
                .foregroundStyle(.white.opacity(0.4))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var latencyText: String {
        tester.pingMs > 0 ? "\(Int(tester.pingMs.rounded())) ms" : "—"
    }

    private var jitterText: String {
        tester.jitterMs > 0 ? "抖动 \(Int(tester.jitterMs.rounded())) ms" : "尚未测速"
    }

    private var downText: String {
        tester.downMbps > 0 ? mbpsText(tester.downMbps) : "—"
    }

    private var upText: String {
        tester.upMbps > 0 ? mbpsText(tester.upMbps) : "—"
    }

    private func mbpsText(_ mbps: Double) -> String {
        if mbps >= 100 { return String(format: "%.0f Mbps", mbps) }
        if mbps >= 10 { return String(format: "%.1f Mbps", mbps) }
        return String(format: "%.2f Mbps", mbps)
    }

    private func mbPerSecond(_ mbps: Double) -> String {
        guard mbps > 0 else { return " " }
        return String(format: "%.1f MB/s", mbps / 8)
    }

    // MARK: - 网络信息

    private var networkInfoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("网络信息")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                if ipInfo.loading {
                    ProgressView()
                        .controlSize(.small)
                        .tint(.white.opacity(0.6))
                } else {
                    Button {
                        Task { await ipInfo.refresh() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }
            }

            infoRow(icon: "wifi", title: "本机 IP", value: ipInfo.localIP, sub: ipInfo.localKind)
            Divider().overlay(.white.opacity(0.08))
            infoRow(icon: "number", title: "MAC 地址", value: ipInfo.macText, sub: ipInfo.macKind)
            Divider().overlay(.white.opacity(0.08))
            infoRow(icon: "globe", title: "公网 IP", value: ipInfo.publicIP, sub: ipInfo.publicPlace)

            if !ipInfo.message.isEmpty {
                Text(ipInfo.message)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Color(hex: 0xF0B37A))
            }
        }
        .padding(18)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .task {
            if ipInfo.updatedAt == nil { await ipInfo.refresh() }
        }
    }

    private func infoRow(icon: String, title: String, value: String, sub: String) -> some View {
        Button {
            UIPasteboard.general.string = value
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x4ADE80))
                    .frame(width: 28, height: 28)
                    .background(Color(hex: 0x4ADE80).opacity(0.14))
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.5))
                    Text(value)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if !sub.isEmpty {
                        Text(sub)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.4))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                Spacer(minLength: 8)
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.25))
            }
        }
        .buttonStyle(.plain)
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("说明")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
            Text("· 数值来自网卡累计字节数，每秒做一次差分，包含所有 App 的流量。")
            Text("· 岛上数字由扩展每秒自测，App 每 2 秒同步一次累计；「已同步」一直不涨就说明系统在拦更新。")
            Text("· 测速用 4 条并发连接打满带宽，一次约消耗 60–100MB 流量，建议 Wi‑Fi 下用。")
            Text("· 本机 IP 取自 en0/蜂窝网卡；公网 IP 与归属地来自 Cloudflare，点一下即可复制。")
            Text("· 后台靠静默音频保活，会略微增加耗电；不用时记得点停止。")
        }
        .font(.system(size: 11.5))
        .foregroundStyle(.white.opacity(0.5))
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
