# Fountype · 思涌 (for macOS)

> **思如泉涌，敲击成词。**

**Fountype（思涌）** 是一款原生 macOS 离线英语单词默写与十指盲打练习应用，源自 [datashowme-me/WordKey](https://github.com/datashowme-me/WordKey) 的核心理念，采用 **单内核 · 双工作区模式（Dual Profile Architecture）** 设计，使用 **纯 Swift + SwiftUI + AppKit + AVFoundation + Swift Charts** 从零构建，无 Electron / WebView / npm 依赖。

## 核心特性

- **双工作区模式（首次启动 1 步选择，随时切换）**：
  - **专注盲打（Focus Mode）**：暖纸浅色 / 深墨暗色极简画布、克制单色键帽、零干扰排布、支持 `⌘K` 全局命令面板。
  - **引导学习（Guided Mode）**：适合学生与启蒙阶段，提供星标打卡进度、柔和马卡龙十指分区键盘、`Press X` 按键浮标提示、音节拆分与侧边栏学员等级卡片。
- **MenuBarExtra 1 分钟微练习弹窗**：点击 macOS 顶部状态栏图标即可展开 60 秒 5 词微练习弹窗，无需打开主窗口即可随时刷词。
- **`⌘K` 全局命令面板**：全键盘检索快速切换 15 套词库、练习模式、双工作区、深浅色主题、机械轴音效与 A4 打印。
- **5 种分离练习模式**：跟打、默写、听写、语境填空（例句自动挖空）、无提示独立测试；常驻 `NSEvent` 键盘捕获（中文输入法下也能直接盲打英文）。
- **真实机械轴音效与 3 级发音管线**：
  - `AVAudioEngine` 复音预解码播放 5 种真实机械轴录音（Cherry 茶轴 / Holy Panda / Gateron 墨黑 / Topre 静电容 / Cherry 青轴）与提示音。
  - 优先在线词典真人语音（本地缓存），离线自动回退至 macOS 原生 `AVSpeechSynthesizer`。
- **15 套内置离线词库 + 6 阶艾宾浩斯生词本**：卡片进度条 + 6 圆点遗忘曲线阶段可视化（0 / 1 / 2 / 4 / 7 / 15 天）、屈折词形归一化、标签编辑、Anki TSV 与 CSV 原生导出。
- **双栏文章提词器**：外刊示范与粘贴/导入 `.txt/.md`，支持「全部 / 新词 / 学习中 / 已掌握」状态筛选与一键导入练习词表。
- **掌握度分析与家长战报**：Apple Swift Charts 14 天双线趋势图、7 天延迟留存复测、成就徽章与高清 PNG 战报导出。
- **分栏实时 A4 默写单打印**：左栏拟真 A4 预览 + 右栏实时参数配置（1/2 栏、音标、下划线、姓名日期栏、底部 Word Bank、字号），直连 macOS `NSPrintOperation` 打印或存为 PDF。

## 系统要求

- macOS 14.0 (Sonoma) 或更高版本
- Swift 5.10+ / Xcode Command Line Tools

## 构建与运行

```bash
chmod +x scripts/build_app.sh
./scripts/build_app.sh
open build/Fountype.app
```

将生成的 `build/Fountype.app` 拖入 `/Applications` 即可像常规 Mac 应用一样使用。

## 快捷键一览

| 快捷键 | 功能 |
| --- | --- |
| `⌘K` | 打开全局命令面板（切词库 / 模式 / 主题 / 音效） |
| `Tab` | 重播当前单词发音 |
| `Esc` | 重置当前单词拼写 / 关闭命令面板 |
| `⌘1` – `⌘4` | 切换 专注练习 / 词库与生词 / 文章提词 / 掌握度战报 |
| `⇧⌘M` | 循环切换 5 种练习模式 |
| `⇧⌘R` | 开始今日艾宾浩斯复习 |
| `⌘P` | 打开 A4 默写单实时预览与打印 |
| `⌘B` | 本地数据备份与恢复 |
| `⌘S` | 收藏 / 移出当前单词 |
| `⌘→` | 跳过当前单词 |
| `⇧⌘L` | 切换暖纸浅色 / 深墨暗色主题 |
| `⌘,` | 打开偏好设置 |

## 词库与音效许可说明

内置词库与机械轴采样音源的开源归属与许可详情见：
- `Resources/dicts/NOTICE.md`
- `Resources/dicts/COPYING.txt` (GPL-3.0)
