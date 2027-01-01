# Kirz Bettbox Fork 说明文档（官方基线版）

> 本文档记录个人 Fork 分支 `kirz-official`（基线由 `uclort/Bettbox` 迁回官方 `appshubcc/Bettbox`）的完整变更、包名并存、严格签名守卫、更新隔离、工作流与覆盖安装说明。

---

## 1. 基线信息

- **上游仓库**：`https://github.com/appshubcc/Bettbox.git`
- **上游分支**：`main`
- **迁移基线 Commit**：`fcc1df4e`（2026-12-25，`Fix profile columns with merged cards (#783)`）
- **当前已合并上游**：正式版 `v1.20.7` @ `1a033967`（`1a0339670ae7`，2027-01-01）；合并方式为标准三方合并，唯一冲突 `lib/views/dashboard/widgets/network_speed.dart` 已人工解决（采用上游新版卡片结构并保留 `_cumulativeTraffic` 累计流量行）
- **应用版本（`pubspec.yaml`）**：`1.20.7+2027010101`（`versionCode = 2027010101`，高于上一基线 `2026122401` 与旧 uclort 基线 `2026121801`，支持同包名同签名直接覆盖安装）
- **上游 v1.20.7 行为变化备忘**：`ProxiesStyle.delayStability` / `smartTakeover` 默认改为开启（Smart 默认开，与 Fork 倍率徽章无冲突）；新增免责声明与更新检查重构（`lib/widgets/disclaimer.dart`）、Android 全量 DNS 劫持、单节点订阅；Fork 更新隔离（`repository` 默认 `Veylune7/Bettbox` + `_enableInAppUpdater` 默认关）不受影响。
- **Flutter 工具链（`.fvmrc`）**：`3.47.9`
- **目标分支**：`Veylune7/Bettbox@kirz-official`

---

## 2. 定制功能清单（共 40 个文件：15 独占新增 + 25 官方修改）

### 2.1 四件搬运功能 + 官方原生能力确认

| 功能 | 涉及文件 | 说明 |
| --- | --- | --- |
| **① 节点倍率新设计（对齐 FlClash Fork 定版样式）** | 新增 `lib/views/proxies/multiplier_badge.dart`、`test/views/proxies/multiplier_badge_test.dart`；改 `lib/views/proxies/card.dart` | 采用五档彩色胶囊样式（`0c255573` 起，对齐 FlClash Fork）：`1x` / 无倍率隐藏不占位；`<1x` 蓝 `#2B8AE2`；`1x~3x` 黄 `#EAB823`；`3x~5x` 橙黄 `#F29F18`；`5x~10x` 橙 `#F27B1A`；`≥10x` 红 `#EF533B`（均为 `StadiumBorder` 胶囊，`18dp` 高、`11dp` 粗体等宽数字）。浅色模式为 `82%` 不透明实色填充 + 白字；深色模式为 `24%`（`≥10x` 为 `26%`）透明填充 + 同色系亮字与细描边。标题层继续清洗倍率片段并保留规整双标签拆行；卡片右上角按倍率文案宽度动态预留避让宽度（与智能/锁定标记并排），不改动底层节点名。 |
| **② 流量占比环 + Top 主机 / IP** | 新增 `lib/views/dashboard/widgets/traffic_ratio_panel.dart`；改 `lib/views/dashboard/widgets/traffic_usage.dart`、`lib/models/traffic_stats.dart`（及 `.g.dart` / `.freezed.dart`） | 保留官方 `dashboardSettled` 动画、`DashboardMarkPadding` 与 2x2 `_LargeTrafficUsage` 骨架；`enable=true`（已改默认开启并同步生成文件）时宽卡（2x1）与竖卡（1x2）渲染代理/直连占比环 + Top 主机/IP；内置跨午夜缓存自动清零与从流量统计页返回强制刷新。 |
| **③ 网速累计** | 改 `lib/views/dashboard/widgets/network_speed.dart`、`network_speed_small.dart` | 复用官方 `totalTrafficProvider`，在大小网速卡中展示本会话累计上行/下行流量，适配官方新版 `_NetworkSpeedSmallContent` + `listEquals` 增量刷新结构，以及 v1.20.7 起网速卡的 `showSpeedTest` 入口与桌面/移动端分栏布局（非 Tile 形态下累计流量行位于速度区与折线图之间）。 |
| **④ Shizuku 保后台标准档** | 新增 7 文件（`IKeepAliveService.aidl`、`ShizukuPlugin.kt`、`KeepAliveUserService.kt`、`ShizukuKeepAliveManager.kt`、`lib/plugins/shizuku.dart`、`lib/views/shizuku_keep_alive.dart`、`test/plugins/shizuku_test.dart`）；改 `build.gradle.kts`、`proguard-rules.pro`、`AndroidManifest.xml`、`MainActivity.kt`、`lib/views/other_setting.dart` | 官方 `dev.rikka.shizuku:api/provider:13.1.5` + 独立 MethodChannel 插件，与 VPN 链路完全隔离；AIDL 无参最小方法面、包名白名单校验、`ProcessBuilder` 参数数组、用完即毁；声明 `rikka.shizuku.ShizukuProvider` 及 `rikka.shizuku.**`/`moe.shizuku.**` R8 keep；已补 `onNullBinding`/`onBindingDied` 快速失败、`shouldShowRequestPermissionRationale()` 永久拒绝引导与「重新检测」loading + SnackBar 反馈；挂在官方 `other_setting.dart` 的 `system` 分组 `BatteryOptimizationItem` 下方。 |
| **⑤ 策略组当前节点 + 延迟** | 0 改动（官方原生） | 官方 `card.dart`（`_ProxyDesc` + `ProxyDelayText`）在默认 `ProxyCardType.expand` 下原生展示子策略组当前选中节点与延迟（未测速时显闪电图标 ⚡）。 |

> **国际化（l10n）约定**：新增中文文案保持硬编码在自定义文件中，不改 `arb/*.arb` 或 `lib/l10n/` 生成文件，避免与上游频繁冲突。

### 2.2 包名并存、严格签名守卫与更新隔离

| 文件 | 改动说明 |
| --- | --- |
| `android/app/build.gradle.kts` | `applicationId = "com.appshub.bettbox.fork"`（`namespace` 保持 `com.appshub.bettbox`）；环境变量优先签名 + `REQUIRE_RELEASE_SIGNING=true` 时缺任一签名凭证直接抛 `GradleException` 失败；开启 `buildFeatures { aidl = true; buildConfig = true }` 并引入 Shizuku 13.1.5。 |
| `android/app/src/main/AndroidManifest.xml` | `<application>` 与 `BettboxTileService` 标签改为 `Bettbox Fork`；声明 `rikka.shizuku.ShizukuProvider`（`authorities="${applicationId}.shizuku"`、`permission="android.permission.INTERACT_ACROSS_USERS_FULL"`）；深链 scheme（`clash`/`clashmeta`/`flclash`/`bettbox`）保留官方原样。 |
| `android/app/src/main/res/values{,-zh-rCN,-zh-rTW,-ru}/strings.xml` | `<string name="bett_box">` 改为 `Bettbox Fork`，统一磁贴、FilesProvider 与桌面小组件默认标题。 |
| `android/app/src/main/kotlin/com/appshub/bettbox/widget/HomeWidgets.kt` | 桌面小组件切换 Action 改为基于 `context.packageName` 动态生成（`${context.packageName}.home_widget.TOGGLE`）。 |
| `lib/common/identity.dart` | `AppIdentity.packageId` 改为 `'com.appshub.bettbox.fork'`。 |
| `lib/common/constant.dart`、`lib/common/updater.dart` | `repository` 默认指向 `'Veylune7/Bettbox'`（支持 `APP_UPDATE_REPOSITORY` 覆写），且 `AppUpdater.isSupported` 默认需显式 `--dart-define=ENABLE_IN_APP_UPDATER=true` 才开启，彻底杜绝从 `appshubcc/Bettbox` 下载原版 APK。 |

---

## 3. GitHub Actions 工作流与 Secrets

- **`.github/workflows/kirz-build-android.yml`**：
  - 监听 `push` 到 `kirz-official` 与 `workflow_dispatch`；
  - 构建 Android arm64-v8a Standard APK（`dart setup.dart android --arch arm64 --env stable --standard`）；
  - **严格签名守卫**：缺少 4 个签名 Secrets（`KEYSTORE_BASE64` / `KEYSTORE_PASSWORD` / `KEY_ALIAS` / `KEY_PASSWORD`）时默认直接失败（`exit 1` + `REQUIRE_RELEASE_SIGNING=true`），仅 `workflow_dispatch` 显式勾选 `allow_debug_fallback=true` 才允许 debug 排障构建；
  - 构建前自动运行 `dart run build_runner build -d` 与两份 Fork 单元测试（`multiplier_badge_test.dart`、`shizuku_test.dart`）。
- **`.github/workflows/kirz-build-windows.yml`**：
  - 监听 `push` 到 `kirz-official` 与 `workflow_dispatch`；运行于 `windows-2022`；
  - 复刻上游 Windows x64 Standard 管线（`core-only --standard` → SHA256 → `helper --core-hash` → `flutter build windows --release` → `package_windows.dart --arch amd64 --standard --portable`），跳过 SignPath 签名不阻塞构建，同时产出版本化安装版 `.exe` 与便携版 `.zip`（均附 `.sha256`）。
- **`.github/workflows/kirz-build-macos.yml`**：
  - 监听 `push` 到 `kirz-official` 与 `workflow_dispatch`；运行于 `macos-latest`，矩阵并行构建 `arm64`（Apple Silicon）与 `amd64`（Intel）Standard 版本；
  - 复用 `dart setup.dart macos --arch <arch> --env stable --standard` 生成 `.dmg`（`amd64` 自动禁用 Impeller），并额外用 `ditto` 打包 `.zip`（均附 `.sha256`）；跳过 Apple 签名与 `CORE_SIGNING_KEY` 不阻塞构建，README 已注明右键打开与 `xattr -cr /Applications/Bettbox.app`。
- **`.github/workflows/kirz-sync-upstream.yml`**：
  - 每周一 UTC 01:17（北京时间 09:17）定时 + `workflow_dispatch` 触发，标准三方合并 `appshubcc/Bettbox@main` 到 `kirz-official`（严禁 `-X theirs`）；
  - `protected_files` 覆盖全部 40 个定制文件（15 新增 + 25 修改）；`guard_errors` 逐项校验包名、签名守卫、更新隔离、Shizuku、倍率、占比环、网速累计、默认统计开关、README（含 `readme/README_zh.md`）与三平台工作流文件存在性；冲突或守卫失败自动开 Issue 并阻断推送。
- **复用现有 Secrets**：`KEYSTORE_BASE64`、`KEYSTORE_PASSWORD`、`KEY_ALIAS`、`KEY_PASSWORD`（Android 必填，桌面端无需）；`SYNC_PAT`（可选，允许同步上游 workflow 变动并级联触发构建）。

---

## 4. 覆盖安装与从旧 `kirz-custom` 过渡说明

- 本分支生成的 Release APK 与此前 `kirz-custom` 正式签名包共享 `com.appshub.bettbox.fork` 包名与同一 Keystore，且 `versionCode`（`2027010101`）高于旧包（`2026121801`），**可直接覆盖安装**：
  - 订阅、配置与本机设置无缝保留（官方 `Config.compatibleFromJson` 自动忽略旧 uclort 扩展字段，`retentionDays: 62` 自动映射至 `90`）；
  - 历史 `.dat` 流量统计无缝保留（Go `gob` 自动忽略 uclort 扩展字段）；
  - Shizuku-Next 永久授权保持有效，无需重新授权。
- **备份注意事项**：如曾使用旧 uclort 基线导出过未加密本地备份（受 uclort 浅层 `toJson()` 缺陷影响可能含明文 WebDAV 凭据或 `backupPassword`），建议覆盖安装官方基线包后删除旧未加密备份并重新导出；若曾上传至公共网盘，建议同步更换对应密码。
