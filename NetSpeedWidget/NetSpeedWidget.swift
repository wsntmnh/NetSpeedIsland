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

struct SpeedLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SpeedAttributes.self) { context in
            LockScreenView(state: context.state)
                .activityBackgroundTint(Color(rgb: 0x0B1512))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.down")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(rgb: 0x4ADE80))
                        Text(context.state.downText)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                    }
                    .padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(rgb: 0x60A5FA))
                        Text(context.state.upText)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                    }
                    .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 14) {
                        Text("本次 ↓ \(context.state.sessionDownText)")
                        Text("本次 ↑ \(context.state.sessionUpText)")
                    }
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.top, 4)
                }
            } compactLeading: {
                Text("↓" + context.state.downCompact)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(rgb: 0x4ADE80))
            } compactTrailing: {
                Text("↑" + context.state.upCompact)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(rgb: 0x60A5FA))
            } minimal: {
                Image(systemName: "arrow.down.circle.fill")
                    .foregroundStyle(Color(rgb: 0x4ADE80))
            }
            .keylineTint(Color(rgb: 0x4ADE80))
        }
    }
}

private struct LockScreenView: View {
    let state: SpeedAttributes.ContentState

    var body: some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 3) {
                Text("下载")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.5))
                Text(state.downText)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(rgb: 0x4ADE80))
                Text("本次 \(state.sessionDownText)")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.45))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("上传")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.5))
                Text(state.upText)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(rgb: 0x60A5FA))
                Text("本次 \(state.sessionUpText)")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.45))
            }
            Spacer(minLength: 0)
            Image(systemName: "speedometer")
                .font(.system(size: 20))
                .foregroundStyle(.white.opacity(0.35))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
