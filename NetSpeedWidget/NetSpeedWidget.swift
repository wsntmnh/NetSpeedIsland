import SwiftUI
import WidgetKit
import ActivityKit

@main
struct NetSpeedWidgets: WidgetBundle {
    var body: some Widget {
        SpeedLiveActivity()
    }
}

private extension Color {
    init(rgb: UInt32) {
        self.init(
            .sRGB,
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255,
            opacity: 1
        )
    }
}

private enum Palette {
    static let down = Color(rgb: 0x4ADE80)
    static let up = Color(rgb: 0x60A5FA)
    static let bg = Color(rgb: 0x0B1512)
}

struct SpeedLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SpeedAttributes.self) { context in
            LockScreenView(state: context.state)
                .activityBackgroundTint(Palette.bg)
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    LiveRate(isDown: true, compact: false, state: context.state)
                        .padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    LiveRate(isDown: false, compact: false, state: context.state)
                        .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    LiveSession(state: context.state)
                        .padding(.top, 4)
                }
            } compactLeading: {
                LiveRate(isDown: true, compact: true, state: context.state)
            } compactTrailing: {
                LiveRate(isDown: false, compact: true, state: context.state)
            } minimal: {
                TimelineView(.periodic(from: .now, by: 2)) { _ in
                    Image(systemName: "arrow.down.circle.fill")
                        .foregroundStyle(Palette.down)
                }
            }
            .keylineTint(Palette.down)
        }
    }
}

/// 每秒自己读一次网卡字节并做差，不依赖 App 推送，所以数字一定会动
private struct LiveRate: View {
    let isDown: Bool
    let compact: Bool
    let state: SpeedAttributes.ContentState

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let sample = LiveSampler.shared.current()
            let rate = isDown ? sample.down : sample.up
            let color = isDown ? Palette.down : Palette.up
            // 扩展读不到网卡时回落到 App 推来的值
            let fallback = isDown ? state.downCompact : state.upCompact
            let text = rate > 0
                ? (compact ? (isDown ? "↓" : "↑") + NetFormat.compact(rate) : NetFormat.rate(rate))
                : (compact ? (isDown ? "↓" : "↑") + fallback : (isDown ? state.downText : state.upText))
            HStack(spacing: compact ? 0 : 5) {
                if !compact {
                    Image(systemName: isDown ? "arrow.down" : "arrow.up")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(color)
                }
                Text(text)
                    .font(.system(size: compact ? 11.5 : 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
    }
}

private struct LiveSession: View {
    let state: SpeedAttributes.ContentState

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let sample = LiveSampler.shared.current()
            let down = sample.sessionDown > 0 ? NetFormat.total(sample.sessionDown) : state.sessionDownText
            let up = sample.sessionUp > 0 ? NetFormat.total(sample.sessionUp) : state.sessionUpText
            HStack(spacing: 14) {
                Text("本次 ↓ \(down)")
                Text("本次 ↑ \(up)")
            }
            .font(.system(size: 11.5))
            .foregroundStyle(.white.opacity(0.6))
        }
    }
}

private struct LockScreenView: View {
    let state: SpeedAttributes.ContentState

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let sample = LiveSampler.shared.current()
            HStack(spacing: 18) {
                metric(title: "下载",
                       value: sample.down > 0 ? NetFormat.rate(sample.down) : state.downText,
                       total: sample.sessionDown > 0 ? NetFormat.total(sample.sessionDown) : state.sessionDownText,
                       color: Palette.down)
                metric(title: "上传",
                       value: sample.up > 0 ? NetFormat.rate(sample.up) : state.upText,
                       total: sample.sessionUp > 0 ? NetFormat.total(sample.sessionUp) : state.sessionUpText,
                       color: Palette.up)
                Spacer(minLength: 0)
                Image(systemName: "speedometer")
                    .font(.system(size: 20))
                    .foregroundStyle(.white.opacity(0.35))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    private func metric(title: String, value: String, total: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(.white.opacity(0.5))
            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("本次 \(total)")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.45))
        }
    }
}
