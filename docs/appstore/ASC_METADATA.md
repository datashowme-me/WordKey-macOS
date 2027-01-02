# Fountype · 思涌 — App Store Connect 提审物料包（v1.0.0 / Build 1）

> 复制粘贴即可用。Bundle ID `me.datashowme.fountype`，多平台 App（macOS 14+ / iPadOS 17+，iPad only，iPhone 不支持）。
> Team `7T5TZY885W`。截图见 `docs/appstore/screenshots/{macos,ipad}`。

---

## 0. 先在 App Store Connect 建 App 记录

> ⚠️ 实测（2026-01-02）：`me.datashowme.fountype` 在 App Store Connect **尚无 App 记录**，上传会报
> `App record with bundle identifier "me.datashowme.fountype" not found on App Store Connect`。
> 这一步只能在 ASC 网页端手工点一次，App Store Connect API 无法代建。

| 字段 | 填写值 |
| --- | --- |
| 平台 | **iOS** + **macOS**（同一个 App 记录，多平台；先在 iOS 建好后在「App 信息」里加 macOS 平台） |
| 名称（zh-Hans） | `Fountype 思涌` |
| 名称（en-US） | `Fountype: Typing & Vocab` |
| 主要语言 | 简体中文（zh-Hans） |
| Bundle ID | `me.datashowme.fountype`（已在开发者后台自动注册） |
| SKU | `fountype-v1` |
| 用户权限 | 完整访问权限 |
| 主分类 | 教育（Education） |
| 次分类 | 效率（Productivity） |
| 价格 | 免费（无内购、无订阅、无广告） |
| 年龄分级 | **4+**（问卷全部选「无」；**不要**勾选「专为儿童设计 / Made for Kids」） |
| Privacy Policy URL | `https://datashowme-me.github.io/WordKey-macOS/privacy.html` |
| Support URL | `https://datashowme-me.github.io/WordKey-macOS/support.html` |
| Marketing URL（可选） | `https://datashowme-me.github.io/WordKey-macOS/` |

> 以上两个法务链接已上线（HTTP 200，GitHub Pages 源为仓库 `main` 分支 `/docs` 目录）。

### 销售范围（Pricing and Availability）

- 取消勾选 **中国大陆（China mainland）**（免 ICP 备案，与 Fruit Wave 一致）。
- 可选：取消勾选欧盟 27 国（免 DSA Trader 信息公示）。若要保留欧盟，需在「Business → Trader Status」提交真实地址与联系方式。

---

## 1. 商店文案（zh-Hans）

**副标题（30 字符内）**

```
离线英语默写 · 十指盲打 · 艾宾浩斯
```

**推广文本（170 字符内）**

```
原生 Swift 打造，无广告、无账号、零联网也能练。五模式默写 + 十指盲打音效 + 6 阶艾宾浩斯复习 + A4 默写单打印，语音与词库全部离线可用。
```

**描述（4000 字符内）**

```
思如泉涌，敲击成词。

Fountype（思涌）是一款纯原生、离线优先的英语单词默写与十指盲打练习应用，为 macOS 与 iPadOS 从零构建，不含 Electron / WebView，无账号、无广告、无追踪。

【双工作区，一个内核】
· 专注盲打：暖纸浅色 / 深墨暗色极简画布、克制单色键帽、零干扰排布，支持 ⌘K 全局命令面板。
· 引导学习：柔和马卡龙十指分区键盘、按键浮标提示、音节拆分、星标打卡与家长战报；外部 AI 默认禁用并需家长验证解锁，保护低龄学习者。

【五种分离练习模式】
跟打（熟悉拼写与指法）· 默写（看释义默写）· 听写（纯听音拼写）· 语境填空（例句自动挖空）· 独立测试（无提示检验真实掌握度）。常驻键盘捕获，中文输入法状态下也能直接盲打英文。

【程序化合成的键击音效】
5 套由 Swift 物理声学算法实时合成的键击音色（温润茶轴 / 石子麻将音 / 沉稳线性轴 / 柔弹静电容 / 清脆段落轴），AVAudioEngine 复音零延迟播放；不包含任何第三方音频素材。

【发音与 3 级管线】
优先系统离线语音 AVSpeechSynthesizer（自动优选 Enhanced / Premium 音色），美音 / 英音一键切换，支持 0.5–1.5 倍速与重复朗读。

【13 套内置离线词库 + 6 阶艾宾浩斯】
内置 42,555 词，覆盖小学、初中、高中、大学、考研、学术与程序员词汇，配合 6 阶遗忘曲线复习（0/1/2/4/7/15 天）、屈折词形归一化、标签编辑与生词本；支持导出 Anki TSV 与 CSV。

【文章提词器】
内置外刊示范文章，也可粘贴或导入 .txt / .md 文本，一键提取生词并按「全部 / 新词 / 学习中 / 已掌握」筛选后加入练习。

【掌握度分析与家长战报】
Swift Charts 绘制近 14 天双线趋势、7 天延迟复测留存、成就徽章，并可导出高清 PNG 战报。

【实时 A4 默写单打印】
左侧拟真 A4 预览、右侧实时调节栏数、音标、下划线、姓名日期栏、Word Bank 与字号，直连系统打印或存为 PDF。

【隐私优先】
无需注册账号；词库、语音、学习记录 100% 存放在设备本地。仅在您主动于「偏好设置」填写自己的第三方 AI API Key 并触发「语境补全」时，才会把当前单词与例句直接发送到您配置的服务商；API Key 仅存本机，导出备份时自动剔除。在引导学习（学生模式）下该功能默认关闭。

【系统要求】
macOS 14.0 Sonoma 或更高；iPadOS 17.0 或更高（需 iPad，支持外接键盘与屏幕虚拟键盘）。

【内置词库许可】
词库数据由 MIT 协议的 ECDICT 重新生成，语境短文为原创；归属与许可详情见应用内「偏好设置 → 关于」。
```

**关键词（100 字符内，逗号分隔，不重复应用名）**

```
背单词,默写,盲打,打字,英语,词典,艾宾浩斯,听写,词库,离线,学习,家长,打印,四六级,考研,雅思,托福
```

**更新说明（1.0.0）**

```
首个 App Store 版本：双工作区模式、五种练习模式、13 套离线词库、6 阶艾宾浩斯复习、文章提词器、掌握度战报、A4 默写单打印与 macOS 菜单栏 1 分钟微练习。
```

---

## 2. 商店文案（en-US）

**Subtitle (≤30 chars)**

```
Offline Dictation & Touch Typing
```

**Promotional Text (≤170 chars)**

```
Native Swift, no ads, no account. Five dictation modes, mechanical-switch typing sounds, spaced-repetition review, A4 worksheet printing — all offline.
```

**Description**

```
Fountype is a native, offline-first English vocabulary dictation and touch-typing studio for macOS and iPadOS, built from scratch in Swift + SwiftUI.

TWO WORKSPACES, ONE ENGINE
· Focus Mode: warm-paper / deep-ink canvas, restrained monochrome keycaps, ⌘K command palette.
· Guided Mode: pastel ten-finger keyboard map, key press bubbles, syllable splits, star check-ins and a parent report — external AI is off by default and requires a parental gate.

FIVE SEPARATE PRACTICE MODES
Copy typing, recall dictation, listening dictation, context cloze and independent testing. Keystrokes are captured reliably even while a Chinese input method is active.

PROCEDURALLY SYNTHESIZED KEY SOUNDS
Five key-feel profiles generated in real time by a Swift physical-acoustics synthesiser and played polyphonically through AVAudioEngine. No third-party audio assets.

PRONUNCIATION PIPELINE
Uses the system offline AVSpeechSynthesizer (prefers Enhanced / Premium voices), with US / UK accent switching, 0.5×–1.5× speed and repeat playback.

13 OFFLINE DICTIONARIES + 6-STAGE SPACED REPETITION
42,555 words covering school, university, postgraduate, academic and programming vocabulary, with Ebbinghaus review stages (0/1/2/4/7/15 days), lemma normalisation, tags, favourites, and Anki TSV / CSV export.

ARTICLE EXTRACTOR
Built-in sample articles plus paste or import .txt / .md, one-tap vocabulary extraction and filtered review.

MASTERY ANALYTICS
14-day dual-line trends, 7-day delayed retention re-testing, achievement badges and a PNG report card.

LIVE A4 WORKSHEET PRINTING
True-to-size A4 preview with column count, phonetics, underlines, name/date header, word bank and font size controls — print or save as PDF.

PRIVACY FIRST
No account, no ads, no tracking. Dictionaries, speech and study records stay on your device. The optional bring-your-own-key AI enrichment only sends the current word and sentence directly to the provider you configure, and is disabled by default in Guided Mode.

Requires macOS 14.0 Sonoma or later; iPadOS 17.0 or later (iPad only).
```

**Keywords (≤100 chars)**

```
vocabulary,spelling,dictation,typing,touch typing,words,english,offline,flashcards,study,exam,writing
```

---

## 3. App 隐私问卷（App Privacy）

| 问题 | 答案 |
| --- | --- |
| 是否采集数据？ | **否 — Data Not Collected** |
| 是否使用追踪（Tracking）？ | 否 |
| 第三方追踪 SDK | 无 |
| 是否使用广告标识符 | 否 |

> 说明依据：`Resources/PrivacyInfo.xcprivacy` 中 `NSPrivacyCollectedDataTypes = []`、`NSPrivacyTracking = false`。
> 可选 BYOK AI 属于「用户主动触发、使用用户自己的服务商账号直连」，开发者不接收、不存储，故不计入开发者采集。

**出口合规（App Encryption Documentation）**

- `ITSAppUsesNonExemptEncryption = false`（Info.plist 已配置），无需上传单独文档。

---

## 4. 审核备注（App Review Information）

```
这个应用无需登录，也没有内购，全部功能开箱可用。

1) 键盘输入：macOS 使用本地 NSEvent 监听（仅在 App 处于前台且窗口活跃时生效，不申请辅助功能权限）；iPadOS 使用 SwiftUI onKeyPress 与外接键盘，同时提供屏幕虚拟键帽，审核设备无外接键盘也能完整测试。

2) 语音：仅使用系统 AVSpeechSynthesizer 离线语音，不请求麦克风权限。

3) 可选 AI（BYOK）：默认关闭。用户需自行在「偏好设置」填写第三方 API Key 才会启用；请求由设备直接发往用户配置的服务商，不经过任何开发者服务器。在「引导学习（学生模式）」下默认禁止该功能，开启需要家长验证。因此 App 未向开发者收集任何数据。

4) 数据存储：全部学习记录写入 App 沙盒内的 Application Support 目录，可通过「数据备份与恢复」导出/导入 JSON。

5) 打印：macOS 使用 App Sandbox 的 print 权限；iPadOS 使用系统 AirPrint / 存为 PDF。

6) 词库版权：全部词库由 MIT 协议的 ECDICT 重新生成，语境短文为原创；详见应用内「偏好设置 → 关于」与仓库中的 Resources/dicts/LICENSE_ATTRIBUTIONS.md。
```

---

## 5. 截图上传顺序

macOS（2880×1800，App Store 接受 16:10）：

| 顺序 | 文件 | 说明 |
| --- | --- | --- |
| 1 | `screenshots/macos/01-practice-focus.png` | 专注练习主界面（精选核心词表 · resilient） |
| 2 | `screenshots/macos/02-library-notebook.png` | 13 套词库与 6 阶生词本 |
| 3 | `screenshots/macos/03-article-extractor.png` | 文章提词器与提取生词 |
| 4 | `screenshots/macos/04-mastery-report.png` | 掌握度战报与 14 天趋势 |
| 5 | `screenshots/macos/05-a4-worksheet.png` | A4 默写单实时预览与打印 |
| 6 | `screenshots/macos/06-command-palette.png` | ⌘K 全局命令面板 |
| 7 | `screenshots/macos/07-dark-focus.png` | 深墨暗色 · 语境填空 |

iPad 13"（2064×2752，竖屏）：

| 顺序 | 文件 | 说明 |
| --- | --- | --- |
| 1 | `screenshots/ipad/01-practice-focus.png` | 专注练习主界面 |
| 2 | `screenshots/ipad/02-guided-learning.png` | 引导学习模式（马卡龙十指键盘） |
| 3 | `screenshots/ipad/03-library-notebook.png` | 词库与生词本 |
| 4 | `screenshots/ipad/04-article-extractor.png` | 文章提词器 |
| 5 | `screenshots/ipad/05-mastery-report.png` | 掌握度战报 |

重新生成：`python3 scripts/tools/capture_store_screenshots.py`（自动写入演示数据 → 启动应用 → 截图 → 合成规范尺寸）。

---

## 6. 提交流程（三条命令）

```bash
# 1) 归档 + 导出双端分发件（构建前确认版本号已递增）
./scripts/release_appstore.sh

# 2) 上传到 App Store Connect（需已建好上面第 0 步的 App 记录）
UPLOAD=1 ./scripts/release_appstore.sh

# 3) 在 ASC 里：选构建 → 填文案/截图/隐私 → 提交审核
```
