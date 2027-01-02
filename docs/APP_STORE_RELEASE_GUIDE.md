# Fountype · 思涌 发布指南（App Store 双端 + GitHub 公证 DMG）

> 账号：Apple Developer Program，Team `7T5TZY885W`（TeamName `peng zhao`，与已上线的 Fruit Wave 同一账号）。
> 工程已完成自动签名配置：`project.yml` 中 `DEVELOPMENT_TEAM: 7T5TZY885W`，`Config/ExportOptions-AppStore.plist` 已就绪。

---

## 一、工程侧已完成的合规与跨端准备

- **零版权红线**：全部离线词库由 MIT 协议 ECDICT 重新生成（12 套 / 42,555 词 + 精选核心词表），`passages.json` 为原创双语短文；无 GPL 数据集、无第三方教材/出版社内容、无商业轴体商标、无第三方音频文件。归属见 `Resources/dicts/LICENSE_ATTRIBUTIONS.md`。
- **程序化音频**：键击音效由 Swift 物理声学算法实时合成（5 套音色），单词朗读仅用系统离线 `AVSpeechSynthesizer`。
- **跨平台**：`Sources/Fountype/` 的 AppKit 依赖已用 `#if os(macOS)` 隔离；文件导入导出一律走 SwiftUI `.fileImporter` / `.fileExporter`；iPadOS 具备 `.onKeyPress` 外接键盘、触控键帽、`AVAudioSession` 与 AirPrint/PDF 打印。
- **上架必需配置**：
  - `Resources/PrivacyInfo.xcprivacy`（`NSPrivacyCollectedDataTypes = []`、`NSPrivacyTracking = false`）
  - `Config/Fountype-AppStore.entitlements`（App Sandbox + 用户选择文件读写 + 打印 + 出站连接）
  - `Config/Info.plist`（`ITSAppUsesNonExemptEncryption = false`、`LSApplicationCategoryType = education`、iPad 四方向 + `UIRequiresFullScreen = false`）
  - `Config/ExportOptions-AppStore.plist`（`method = app-store-connect`、`teamID = 7T5TZY885W`）
- **签名链路已实测**：`xcodebuild -allowProvisioningUpdates` 可自动拉取
  - iOS：`iOS Team Store Provisioning Profile: me.datashowme.fountype` → `Fountype.ipa`（Apple Distribution）
  - macOS：`Mac Team Store Provisioning Profile: me.datashowme.fountype` → `Fountype.pkg`（3rd Party Mac Developer Installer）

---

## 二、第 1 步：上线隐私政策与技术支持页（GitHub Pages）

隐私政策与支持页现在就在仓库的 `docs/` 根目录（`docs/index.html`、`docs/privacy.html`、`docs/support.html`），可直接作为 Pages 源：

已通过 API 启用：**Settings → Pages** → Branch `main`，目录 **`/docs`**（`https://datashowme-me.github.io/WordKey-macOS/`）。
2. 拿到两个公网 HTTPS 地址填入 App Store Connect：
   - **Privacy Policy URL**：`https://datashowme-me.github.io/WordKey-macOS/privacy.html`
   - **Support URL**：`https://datashowme-me.github.io/WordKey-macOS/support.html`
   - **Marketing URL**（可选）：`https://datashowme-me.github.io/WordKey-macOS/`

> 若沿用 Fruit Wave 的独立法务仓库做法（`fountype-legal`），把 `docs/*.html` 拷过去即可，链接保持相对路径。

---

## 三、第 2 步：App Store Connect 建记录 + 填文案

完整可复制粘贴的文案、隐私问卷、审核备注、截图顺序见 **`docs/appstore/ASC_METADATA.md`**。要点：

- 建**多平台** App 记录：Bundle ID `me.datashowme.fountype`，SKU `fountype-v1`，主语言简体中文，分类 教育 / 次分类 效率，免费。
- 销售范围取消勾选**中国大陆**（免 ICP 备案）；可选取消欧盟 27 国（免 DSA Trader 信息公示）。
- 年龄分级 **4+**，不要勾选「专为儿童设计」。
- App 隐私问卷：**Data Not Collected**（与隐私清单一致）。
- 截图：`docs/appstore/screenshots/macos`（2880×1800，7 张）、`docs/appstore/screenshots/ipad`（2064×2752，5 张）。

截图可用脚本重新生成（会写入演示数据、启动应用、自动截窗口并合成规范尺寸）：

```bash
python3 scripts/tools/capture_store_screenshots.py --platform both
```

---

## 四、第 3 步：归档、导出、上传

```bash
# 归档 + 导出双端分发件到 build/appstore/{ios,macos}
./scripts/release_appstore.sh

# 归档 + 导出 + 直接上传 App Store Connect（需先完成第 2 步的 App 记录）
UPLOAD=1 ./scripts/release_appstore.sh

# 常用变体
PLATFORM=ios ./scripts/release_appstore.sh          # 只处理一个平台
SKIP_ARCHIVE=1 ./scripts/release_appstore.sh        # 复用已有 .xcarchive 重新导出/上传
```

递增版本号：改 `project.yml` 的 `MARKETING_VERSION`（商店版本）与 `CURRENT_PROJECT_VERSION`（Build 号），再 `xcodegen generate`。

> 本机 `xcode-select -p` 当前指向 `/Library/Developer/CommandLineTools`（缺少 SwiftUI 宏插件）。
> 脚本内部已自动 `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`；若在其它终端跑 `swift build` / `xcodebuild`，请先执行
> `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`。

提审后可在 **TestFlight → 外部测试** 创建公开链接，作为国内 iPad 用户免 ICP 的安装通道。

---

## 五、可选的 GitHub Releases 公证 DMG（国内 macOS 直装）

App Store 之外的第二条分发通道（下载量不受沙盒限制、可覆盖中国大陆用户）：

1. Xcode → Settings → Accounts 中确认已生成 **Developer ID Application** 证书（当前钥匙串中只有 Apple Development，需要时在开发者后台另建一张）。
2. 保存公证凭证：
   ```bash
   xcrun notarytool store-credentials "fountype-notary" \
     --apple-id "你的AppleID" --team-id 7T5TZY885W --password "App专用密码"
   ```
3. 打包 + 签名 + 公证 + 装订：
   ```bash
   SIGN_IDENTITY="Developer ID Application: peng zhao (7T5TZY885W)" \
   NOTARY_PROFILE="fountype-notary" \
   ./scripts/release_dmg.sh
   ```
   ⚠️ `release_dmg.sh` 依赖 `scripts/build_app.sh` 的 `swift build`，需要先修正上面 `xcode-select` 指向，否则会因 SwiftUI 宏插件缺失失败。

---

## 六、提审前自检清单

- [x] `xcodebuild archive`（macOS / iOS）双端通过
- [x] `-exportArchive` 双端分发签名通过（Apple Distribution / 3rd Party Mac Developer Installer）
- [x] 11 个单元测试通过（`xcodebuild test -destination 'platform=macOS'`）
- [x] 沙盒下可启动、容器可写入
- [x] App 图标 1024×1024 无 alpha
- [x] 隐私清单随包、`NSPrivacyCollectedDataTypes = []`
- [x] 出口合规 `ITSAppUsesNonExemptEncryption = false`
- [x] App Store Connect 记录已创建：App ID `6855380862`（多平台 iOS + macOS，名称 Fountype 思涌，SKU fountype-v1）
- [x] 文案 + 截图已填、构建已上传并选中（1.0.0 / Build 1，iOS 与 macOS）
- [x] App 隐私问卷「Data not collected」已发布；隐私政策 URL 已填
- [x] 年龄分级 4+、内容权利声明、主/次分类（教育 / 效率）
- [x] 定价 Free（175 国 $0.00）、销售范围 174 国（已取消中国大陆）
- [x] App Review 联系方式与审核备注（iOS 与 macOS 两个版本页各自填写）
- [x] **已提交审核：2027-01-02，iOS 1.0 与 macOS 1.0 均处于 Waiting for Review**

> 团队权限：`zs672087110@gmail.com`（Account Holder / Admin，Apple ID 邮箱收审核通知）；`datashowme@gmail.com` 已升级为 **App Manager + Create Apps** 且 **All Apps** 访问权限（2027-01-02）。
> 发布方式已设为「手动发布（Manually release this version）」：审核通过后需在 App Store Connect → 该 App → 点「Release this version」才会正式上架。
> 审核结果会发到 Apple ID 邮箱；可在 App Store Connect → App Review 页查看进度。
- [x] 隐私政策 / 支持 URL 已公网可访问（GitHub Pages main//docs，已上线）
- [ ] 审核备注已填写（BYOK 说明 + 无登录/无内购说明）
- [ ] 版本号已按本次发布递增
