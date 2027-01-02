# Fountype · 思涌 双轨发布指南（海外 App Store + GitHub 公证安装包）

本文档用于配合你的 Apple Developer 账号完成：
1. **全球 App Store（不含中国大陆区，免 ICP 备案）**：macOS + iPadOS 通用免费版
2. **TestFlight 公开链接**：国内 iPadOS 用户免费安装通道（免 ICP 备案）
3. **GitHub Releases 公证 `.dmg`**：国内 macOS 用户双击直装通道（无安全警告）

---

## 一、已完成的合规与跨端准备

- **零版权红线**：
  - 内置 12 套离线词库（42,555 词，5.38 MB）全部由 **MIT 协议 ECDICT** 重新生成，配合 62 篇原创双语短文（`Resources/dicts/LICENSE_ATTRIBUTIONS.md`）；已彻底移除全部 GPL-3.0 文件、第三方教材/出版社商标与考试机构名称。
  - 已彻底移除有道 / Google 非官方在线发音抓取，100% 使用苹果系统离线 `AVSpeechSynthesizer`。
  - 已删除全部第三方 `.mp3`/`.wav` 音效与商业轴体商标，改为纯 Swift 物理声学合成的 5 套原创轴体音效。
- **跨平台解耦完成**：
  - `Sources/Fountype/` 所有 `AppKit` 依赖已通过 `#if os(macOS)` / `#if os(iOS)` 隔离；
  - 文件导入导出统一采用 SwiftUI `.fileImporter` / `.fileExporter`（原生支持 App Sandbox 与 iPadOS 文件 App）；
  - iPadOS 已补齐外接键盘 `.onKeyPress` + 触控虚拟键帽、`AVAudioSession`、AirPrint A4 PDF 打印与退后台自动持久化。
- **上架必需配置文件已就绪**：
  - `Resources/PrivacyInfo.xcprivacy`（苹果强制隐私清单）
  - `Config/Fountype-AppStore.entitlements`（Mac App Store 沙盒权限）
  - `Config/Fountype-Direct.entitlements`（GitHub 直发 Hardened Runtime 权限）
  - `docs/site/`（中英双语主页、隐私政策页、技术支持页，可直接开 GitHub Pages）

---

## 二、第 1 步：发布隐私政策与技术支持页（GitHub Pages）

1. 将本仓库推送到 GitHub 后，进入仓库 **Settings → Pages**。
2. Source 选择 `Deploy from a branch` → Branch `main` → 目录选择 `/docs`（或将 `docs/site` 设为根路径部署至 Cloudflare Pages / GitHub Pages）。
3. 拿到两个公网 HTTPS 地址填进 App Store Connect：
   - **Privacy Policy URL**：`https://<你的域名或github.io>/.../privacy.html`
   - **Support URL**：`https://<你的域名或github.io>/.../support.html`

---

## 三、第 2 步：发布 GitHub Releases 公证 macOS `.dmg`（立刻可发）

1. 在 Xcode → Settings → Accounts 中下载你的 **Developer ID Application** 证书。
2. 查看证书名称：
   ```bash
   security find-identity -v -p codesigning
   ```
3. 一次性保存 Apple 公证凭证（需在 appleid.apple.com 生成 App 专用密码）：
   ```bash
   xcrun notarytool store-credentials "fountype-notary" \
     --apple-id "你的AppleID邮箱" \
     --team-id "你的10位TeamID" \
     --password "App专用密码"
   ```
4. 一键打包、签名、公证、装订票据：
   ```bash
   SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
   NOTARY_PROFILE="fountype-notary" \
   ./scripts/release_dmg.sh
   ```
5. 将生成的 `build/Fountype-1.3.0-arm64.dmg` 上传至 GitHub Releases 即可。

---

## 四、第 3 步：打包上架海外 App Store（macOS + iPadOS 通用版）

1. 安装完整版 **Xcode**，新建 **Multiplatform → App** 工程：
   - Product Name：`Fountype`
   - Bundle Identifier：`me.datashowme.fountype`
   - Supported Destinations：勾选 **macOS (14.0+)** 与 **iPad (iPadOS 17.0+)**
2. 将以下目录/文件拖入工程并勾选 Target Membership：
   - `Sources/Fountype/`（全部 Swift 源码）
   - `Resources/dicts/`（作为 **Folder Reference** 蓝文件夹加入 Copy Bundle Resources，确保运行期 `Bundle.main.resourceURL/dicts/` 可访问）
   - `Resources/PrivacyInfo.xcprivacy`
   - `Resources/icon/fountype_icon_source.jpg` → 生成 1024×1024 PNG 放入 `Assets.xcassets/AppIcon`
3. 在 Target → **Signing & Capabilities** 中：
   - macOS 使用 `Config/Fountype-AppStore.entitlements`（App Sandbox + User Selected Files Read/Write + Printing + Outgoing Connections Client）
   - Info 中添加 `ITSAppUsesNonExemptEncryption = NO`、`LSApplicationCategoryType = public.app-category.education`
4. 在真机 / iPad 模拟器测试横竖屏、分屏（Split View）、外接键盘与 AirPrint，截取：
   - macOS 截图 3–5 张（`2880×1800`）
   - iPad 13" 截图 3–5 张（`2752×2064` 横屏推荐）
5. **Product → Archive** 上传至 App Store Connect：
   - 在 **定价与销售范围 → 销售范围** 中 **取消勾选「中国大陆」**（免 ICP 备案）
   - 分类选 **教育（Education）**（勿勾选儿童专类）
   - 在 **TestFlight → 外部测试** 创建公开链接，分享给国内 iPad 用户免费使用。
