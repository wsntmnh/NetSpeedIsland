import SwiftUI

struct ContentView: View {
    @StateObject private var monitor = SpeedMonitor.shared

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x0B1512), Color(hex: 0x123A32)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 22) {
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

                notes

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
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

    private var notes: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("说明")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
            Text("· 数值来自网卡累计字节数，每秒做一次差分，包含所有 App 的流量。")
            Text("· 灵动岛只有 iPhone 14 Pro 及之后的机型有，其它机型会在锁屏实时活动里显示。")
            Text("· 岛上数字由扩展每秒自测，App 每 2 秒同步一次累计；「已同步」一直不涨就说明系统在拦更新。")
            Text("· 后台靠静默音频保活，会略微增加耗电；不用时记得点停止。")
        }
        .font(.system(size: 11.5))
        .foregroundStyle(.white.opacity(0.5))
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
