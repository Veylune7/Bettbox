<div align="center">

<img src="../snapshots/icon.png" alt="Bettbox Fork" width="88" />

<h1>Bettbox Fork</h1>

<p>基于官方 <a href="https://github.com/appshubcc/Bettbox">appshubcc/Bettbox</a> 主线维护的个人定制分支（<code>kirz-official</code>）<br />独立包名与原版并存 · 节点倍率徽章 · 流量占比环与网速累计小组件 · Shizuku 后台保活</p>

<p>
  <a href="https://github.com/Veylune7/Bettbox/releases/tag/kirz-v1.20.7"><img src="https://img.shields.io/badge/Release-kirz--v1.20.7-238636?style=flat-square&labelColor=1f2328" alt="Release kirz-v1.20.7" /></a>
  <a href="https://github.com/Veylune7/Bettbox/actions/workflows/kirz-build-android.yml"><img src="https://github.com/Veylune7/Bettbox/actions/workflows/kirz-build-android.yml/badge.svg?branch=kirz-official" alt="Kirz Build Android" /></a>
  <a href="https://github.com/Veylune7/Bettbox/actions/workflows/kirz-build-windows.yml"><img src="https://github.com/Veylune7/Bettbox/actions/workflows/kirz-build-windows.yml/badge.svg?branch=kirz-official" alt="Kirz Build Windows" /></a>
  <a href="https://github.com/Veylune7/Bettbox/actions/workflows/kirz-build-macos.yml"><img src="https://github.com/Veylune7/Bettbox/actions/workflows/kirz-build-macos.yml/badge.svg?branch=kirz-official" alt="Kirz Build macOS" /></a>
  <a href="https://github.com/appshubcc/Bettbox"><img src="https://img.shields.io/badge/Upstream-appshubcc%2FBettbox-1f6feb?style=flat-square&labelColor=1f2328" alt="Upstream appshubcc/Bettbox" /></a>
  <a href="../LICENSE"><img src="https://img.shields.io/github/license/Veylune7/Bettbox?style=flat-square&labelColor=1f2328" alt="GPL-3.0 License" /></a>
</p>

<p>
  <a href="#项目简介">项目简介</a> &nbsp;·&nbsp;
  <a href="#定制功能清单">定制功能清单</a> &nbsp;·&nbsp;
  <a href="#下载与安装">下载与安装</a> &nbsp;·&nbsp;
  <a href="#同步上游">同步上游</a> &nbsp;·&nbsp;
  <a href="#上游关键资源">上游关键资源</a> &nbsp;·&nbsp;
  <a href="#致谢与开源协议">致谢与开源协议</a>
</p>

<p>
  <sub>
    上游文档：<a href="https://github.com/appshubcc/Bettbox/blob/main/README.md">简体中文</a> &nbsp;/&nbsp;
    <a href="https://github.com/appshubcc/Bettbox/blob/main/readme/README_en.md">English</a> &nbsp;·&nbsp;
    <a href="../KIRZ_FORK_NOTES.md">完整定制技术说明（KIRZ_FORK_NOTES.md）</a>
  </sub>
</p>

<br />

<img src="../snapshots/home.jpg" alt="Bettbox 界面预览" width="100%" />

</div>

<br />

## 项目简介

本仓库（`Veylune7/Bettbox`，分支 `kirz-official`）是基于官方 **[appshubcc/Bettbox](https://github.com/appshubcc/Bettbox)** `main` 分支维护的个人定制 Fork（官方基线版），提供 **Android（`arm64-v8a` Standard）、Windows（`x64` Standard）与 macOS（`arm64` + `amd64` Standard）** 三平台构建产物。

| 项目 | 上游官方版（Bettbox） | 本 Fork（Bettbox Fork） |
| --- | --- | --- |
| 基线来源 | `appshubcc/Bettbox@main` | `appshubcc/Bettbox@main`（官方基线直出，当前已合并上游 `v1.20.7` @ `1a033967`） |
| Android 包名 | `com.appshub.bettbox` | `com.appshub.bettbox.fork`（可与原版并存） |
| 应用 / 磁贴名称 | `Bettbox` | `Bettbox Fork`（Android） |
| 更新源隔离 | `appshubcc/Bettbox` | `Veylune7/Bettbox`（默认禁用应用内下载器） |
| 维护构建产物 | 全平台（含 Windows SignPath 签名） | Android `arm64-v8a` APK（固定 Release 签名）、Windows `x64`（`.exe` / `.zip`）、macOS `arm64` & `amd64`（`.dmg` / `.zip`） |

## 定制功能清单

在完整继承官方 Mihomo 内核、模块化首页、WebDAV 加密同步与覆写脚本 UI 联动等原生能力的基础上，本分支包含以下定制：

- **官方基线（`appshubcc/Bettbox@main`）**：
  直接基于官方主线构建与同步（从早期第三方基线迁回官方基线），完整保留官方原生功能（包括默认展开卡片下的策略组当前选中节点与延迟展示），且不修改 `arb/*.arb` 多语言文件，最小化上游同步冲突。
- **节点倍率徽章**：
  与 FlClash Fork 统一采用五档彩色胶囊：`1x` 及无倍率自动隐藏不占位；`<1x` 蓝、`1x~3x` 黄、`3x~5x` 橙黄、`5x~10x` 橙、`≥10x` 红，浅色为实色填充白字、深色为半透明填充亮字；同时在标题展示层清洗重复倍率片段与规整拆行，不改动底层节点名称。
- **占比环 + 网速累计小组件**：
  - **流量占比环与 Top 主机 / IP**：默认开启流量统计，首页流量统计宽卡（2×1）与竖卡（1×2）展示代理/直连占比环与 Top 主机/IP，内置跨午夜缓存自动清零与返回刷新；
  - **网速累计流量**：首页大小网速卡片复用官方 `totalTrafficProvider`，实时展示本会话累计上行/下行流量。
- **Shizuku 后台保活（标准档）**：
  集成官方 `dev.rikka.shizuku`（`13.1.5`）与独立 MethodChannel、按需 UserService（用完即毁），与 VPN 主链路完全隔离；支持电池优化白名单、`RUN_IN_BACKGROUND`、`RUN_ANY_IN_BACKGROUND`、活跃待机桶四项标准保活与逐项回读验证，入口位于「其他设置 → 系统 → Shizuku 后台保活」。
- **包名并存、严格签名与更新隔离**：
  独立包名 `com.appshub.bettbox.fork`、应用名 `Bettbox Fork`，桌面小组件切换 Action 动态绑定当前包名；CI 严格校验 Release Keystore，且默认禁用应用内下载器，避免误拉取或误装官方原版包。

> 详细文件改动清单、守卫规则与覆盖升级说明，请查阅 **[KIRZ_FORK_NOTES.md](../KIRZ_FORK_NOTES.md)**。

## 下载与安装

### 1. 推荐：GitHub Releases（`kirz-v1.20.7`）

前往 **[Release `kirz-v1.20.7`](https://github.com/Veylune7/Bettbox/releases/tag/kirz-v1.20.7)**（或查看 [全部 Releases](https://github.com/Veylune7/Bettbox/releases)）下载已发布的 Android `arm64-v8a` Standard Release APK 及后续三平台发版包与 `.sha256` 校验文件。

### 2. 三平台最新构建产物：GitHub Actions（Artifacts）

如需下载 `kirz-official` 分支最新三平台构建产物（下载 Actions Artifact 需登录 GitHub 账号）：

| 平台 | 架构 / 形态 | 签名状态 | Actions 构建入口 | 产物命名（均附 `.sha256`） |
| --- | --- | --- | --- | --- |
| **Android** | `arm64-v8a` Standard APK | 固定个人 Release 签名 | [Kirz Build Android arm64 APK](https://github.com/Veylune7/Bettbox/actions/workflows/kirz-build-android.yml) | `Bettbox-Fork-v<ver>-<sha>-android-standard-arm64-v8a.apk` |
| **Windows** | `x64`（`amd64`）Standard 安装版 + 便携版 | 未签名（不含 SignPath） | [Kirz Build Windows x64](https://github.com/Veylune7/Bettbox/actions/workflows/kirz-build-windows.yml) | `Bettbox-Fork-v<ver>-<sha>-windows-standard-amd64-setup.exe`<br>`Bettbox-Fork-v<ver>-<sha>-windows-standard-amd64-portable.zip` |
| **macOS** | Apple Silicon（`arm64`）+ Intel（`amd64`）Standard | 未签名 / 未公证 | [Kirz Build macOS](https://github.com/Veylune7/Bettbox/actions/workflows/kirz-build-macos.yml) | `Bettbox-Fork-v<ver>-<sha>-macos-standard-<arch>.dmg`<br>`Bettbox-Fork-v<ver>-<sha>-macos-standard-<arch>.zip` |

下载方式：打开对应工作流 → 进入 `kirz-official` 分支最近一次成功的运行记录 → 在底部 **Artifacts** 下载压缩包并解压，核对 `.sha256` 后安装使用。

### 安装、并存与平台注意事项

- **Android（同机并存与覆盖升级）**：
  - 包名为 `com.appshub.bettbox.fork`，可与官方原版 `Bettbox`（`com.appshub.bettbox`）共存，互不覆盖数据；保留 `clash://`、`clashmeta://`、`flclash://`、`bettbox://` 深链 scheme。
  - **从旧 `kirz-custom` 覆盖安装**：本分支 Release APK 与旧 `kirz-custom` 正式签名包共享同一包名与签名且 `versionCode` 更高，可直接覆盖安装并无缝保留订阅、配置、历史 `.dat` 流量统计与 Shizuku 永久授权（旧版未加密本地备份安全提示见 [KIRZ_FORK_NOTES.md](../KIRZ_FORK_NOTES.md#4-%E8%A6%86%E7%9B%96%E5%AE%89%E8%A3%85%E4%B8%8E%E4%BB%8E%E6%97%A7-kirz-custom-%E8%BF%87%E6%B8%A1%E8%AF%B4%E6%98%8E)）。
- **Windows（未签名 SmartScreen 与并存说明）**：
  - 本 Fork 桌面端不包含上游 SignPath 代码签名，首次运行安装程序或便携版时 Windows Defender SmartScreen 可能拦截，点击 **「更多信息 → 仍要运行」** 即可；
  - 安装版 `.exe` 沿用上游安装目录与服务名，若需与上游官方安装版同机并存，请直接使用便携版 `.zip`。
- **macOS（未签名应用首次打开 / 去隔离命令）**：
  - Apple Silicon（M 系列芯片）请下载 `arm64` 包，Intel Mac 请下载 `amd64` 包（`setup.dart` 构建 `amd64` 时已自动关闭 Impeller）；
  - 由于个人 Fork 未做 Apple Developer 签名与公证，将 `Bettbox.app` 拖入 `/Applications` 或解压 `.zip` 后，首次打开若 Gatekeeper 提示「无法验证开发者」或「已损坏，无法打开」：
    1. **右键打开**：在访达中右键点击 `Bettbox.app` → 选择「打开」→ 在弹窗中再次点击「打开」（macOS 15+ 若被拦可在「系统设置 → 隐私与安全性」底部点击「仍要打开」）；
    2. **终端去隔离属性（推荐，提示“已损坏”时必用）**：
       ```bash
       xattr -cr /Applications/Bettbox.app
       ```
- **其他平台与架构**：如需 Linux、Windows `arm64`、Android TV 或含 SignPath 签名的官方包，请前往 **[上游 Bettbox Releases](https://github.com/appshubcc/Bettbox/releases/latest)**。

<details>
<summary><strong>从源码构建（Android / Windows / macOS Standard 示例）</strong></summary>

CI 锁定工具链为 Flutter `3.47.9`（见 `.fvmrc`）、Go `1.26`（MetaCubeX 构建）、Rust（对应平台 target）；Android 另需 Java `21` 与 NDK `28.2.13676358`，Windows 需 Inno Setup 6，macOS 需 Xcode、CocoaPods 与 `appdmg`。

```bash
git clone -b kirz-official https://github.com/Veylune7/Bettbox.git
cd Bettbox
flutter pub get
dart run build_runner build -d
# Android arm64 Standard
dart setup.dart android --arch arm64 --env stable --standard
# macOS Standard（arm64 或 amd64）
dart setup.dart macos --arch arm64 --env stable --standard
```

Windows x64 请参考 [`.github/workflows/kirz-build-windows.yml`](../.github/workflows/kirz-build-windows.yml) 分步编译 `core-only`、`helper`、`flutter build windows` 并调用 `package_windows.dart --arch amd64 --standard --portable`。产物输出至 `dist/` 目录。

</details>

## 同步上游

本分支通过 **[`Kirz Sync Upstream`](../.github/workflows/kirz-sync-upstream.yml)** 自动同步官方 `appshubcc/Bettbox@main`：

- **自动同步周期**：每周一 UTC `01:17`（北京时间 `09:17`）定时触发，亦支持手动触发（`workflow_dispatch`）。
- **合并与守卫机制**：执行标准三方合并（严禁 `-X theirs`），合并后逐项校验定制保护清单与关键不变量（包名、严格签名、更新隔离、倍率徽章、占比环、网速累计、默认流量统计与 Shizuku 模块）；若发生冲突或校验失败，自动中止并创建通知 Issue。

<details>
<summary><strong>本地手动同步与冲突处理命令</strong></summary>

```bash
git fetch origin kirz-official
git checkout kirz-official
git remote add upstream https://github.com/appshubcc/Bettbox.git 2>/dev/null || true
git fetch upstream main
git merge upstream/main
# 解决冲突并确认各项定制与包名/更新隔离完好后推送
git push origin kirz-official
```

</details>

## 上游关键资源

- **上游仓库与官方下载**：[appshubcc/Bettbox](https://github.com/appshubcc/Bettbox) · [上游 Releases](https://github.com/appshubcc/Bettbox/releases/latest) · [Mihomo 内核](https://github.com/MetaCubeX/mihomo)
- **上游文档与常见问题**：[上游 README（简体中文）](https://github.com/appshubcc/Bettbox/blob/main/README.md) · [上游 README（English）](https://github.com/appshubcc/Bettbox/blob/main/readme/README_en.md) · [覆写脚本 UI 适配说明](https://github.com/appshubcc/Bettbox#script-ui)
- **上游社区频道**：[Telegram 交流群](https://t.me/bettbox_chat) · [Telegram 频道](https://t.me/appshub_channel)

> **问题反馈分流**：
> - 本 Fork 定制功能（倍率徽章、流量占比环、网速累计、Shizuku 保后台、包名并存与构建）相关问题，请提交至 **[本仓库 Issues](https://github.com/Veylune7/Bettbox/issues)**；
> - 属于上游官方原版或 Mihomo 内核的通用问题，请先对照原版并反馈至 **[appshubcc/Bettbox Issues](https://github.com/appshubcc/Bettbox/issues)**。

## 致谢与开源协议

### 致谢

- **[appshubcc/Bettbox](https://github.com/appshubcc/Bettbox)**：感谢官方维护团队打造的轻量高效跨平台网络工具箱与所有 [Contributors](https://github.com/appshubcc/Bettbox/graphs/contributors)
- **[FlClash](https://github.com/chen08209/FlClash)**：感谢项目起源与原作者的开创性工作
- **[Mihomo](https://github.com/MetaCubeX/mihomo)**：强大灵活的核心驱动
- **[Shizuku](https://github.com/RikkaApps/Shizuku)**：提供标准系统级授权能力

同时致谢上游参考过的开源项目：[Zashboard](https://github.com/Zephyruso/zashboard)、[CMFA](https://github.com/MetaCubeX/ClashMetaForAndroid)、[Sparkle](https://github.com/xishang0128/sparkle)、[SFA](https://github.com/SagerNet/sing-box-for-android)、[HUSI](https://github.com/xchacha20-poly1305/husi)、[V2rayN](https://github.com/2dust/v2rayN)、[Bett-rules](https://github.com/appshubcc/bett-rules)。

### 开源协议

本项目基于 Bettbox 衍生开发，继续采用 **[GNU General Public License v3.0 (GPL-3.0)](../LICENSE)** 开源协议发布。
