# 网速岛 NetSpeed

在 iPhone 灵动岛（Live Activity）上显示实时网速：↓ 下载 / ↑ 上传，附带本次会话累计。

## 实现要点

- **显示通道**：ActivityKit + WidgetKit 扩展。灵动岛不能由 App 本体直接画，必须走 Live Activity；
  紧凑视图只给左右各一小块，所以显示的是 `↓12.3M` / `↑1.2M` 这种压缩写法，展开后才有完整数值和累计流量。
- **测速来源**：`getifaddrs` 读 `en*` / `pdp_ip*` 各网卡的累计字节数（`ifi_ibytes` / `ifi_obytes`），
  每秒做差得到速率，所以统计的是整机流量（含其他 App），不需要 VPN、也不需要任何特殊权限。
- **后台存活**：iOS 暂停后台 App 后拿不到网卡数据，这里用「静默音频」保活（`UIBackgroundModes: audio` + 极低音量循环播放）。
  代价是略增耗电；不需要时点「停止显示」会同时结束音频和 Live Activity。
- **推送节奏**：1 秒采样，1.5 秒推一次 Live Activity，避免系统节流。

## 限制

- 灵动岛只有 iPhone 14 Pro / 15 / 16 / 17 系列有；其它机型在锁屏实时活动里显示。
- 锁屏/通知里要能看到，需要系统设置 → 通知 → 网速岛 → 打开「实时活动」。
- 免签名侧载：Live Activity 本身不需要额外 entitlement，但极少数侧载器在重签名嵌套 appex 时会失败，装不上就换 Sideloadly。

## 构建

`xcodebuild -project NetSpeed.xcodeproj -scheme NetSpeed -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO build`
CI 会打成未签名 ipa。

## 许可

MIT。
