# WordKey for macOS

原生 macOS 离线英语单词默写与十指盲打练习应用，参考 [datashowme-me/WordKey](https://github.com/datashowme-me/WordKey) 设计，使用 **纯 Swift + SwiftUI + AppKit + AVFoundation + Swift Charts** 从零重构，无 Electron / WebView / npm 依赖。

## 核心特性

- **专注练习工作台**：支持 5 种分离练习模式（跟打、默写、听写、语境填空、无提示独立测试），基于 `NSEvent` 实现零延迟物理键盘捕获。
- **十指盲打指法键盘**：原生 SwiftUI + `Canvas` 绘制分区色标 QWERTY 键盘、F/J 基准凸点及贝塞尔击键轨迹引导。
- **真实机械轴音效与 3 级发音管线**：
  - `AVAudioEngine` 复音预解码播放 5 种真实机械轴录音（Cherry 茶轴 / Holy Panda / Gateron 墨黑 / Topre 静电容 / Cherry 青轴）与提示音。
  - 优先在线词典真人语音（本地磁盘缓存），离线无缝回退至 macOS 原生 `AVSpeechSynthesizer`。
- **15 套内置离线词库**：涵盖沪教/人教/外研小初高、美国小学 K–5、RAZ 分级、Word Power 词根、程序员、四六级、雅思、托福、考研、Oxford 5000，附同步双语短文。
- **个人生词本与艾宾浩斯遗忘曲线**：6 阶间隔复习（0 / 1 / 2 / 4 / 7 / 15 天）、屈折词形归一化、标签管理、Anki TSV 与 CSV 导出。
- **文章提词器**：内置外刊示范文章，支持粘贴英文文本或导入 `.txt/.md` 一键提词练习。
- **掌握度看板与家长战报**：Apple Swift Charts 14 天趋势图、7 天延迟留存验证、成就徽章及高清 PNG 战报导出。
- **原生 A4 纸质默写单打印**：调用 macOS 原生 `NSPrintOperation` 直接打印或另存 PDF。
- **隐私优先本地存储**：学习数据保存于 `~/Library/Application Support/WordKey/state.json`，支持 JSON 备份合并/覆盖恢复与可选 BYOK AI 语境释义。
- **原生菜单栏与状态栏入口**：集成 `MenuBarExtra` 今日复习提示与全套 macOS 快捷键。

## 系统要求

- macOS 14.0 (Sonoma) 或更高版本
- Swift 5.10+ / Xcode Command Line Tools

## 构建与运行

一键编译并打包原生 `WordKey.app`：

```bash
chmod +x scripts/build_app.sh
./scripts/build_app.sh
open build/WordKey.app
```

将生成的 `build/WordKey.app` 拖入 `/Applications` 即可像常规 Mac 应用一样使用。

## 快捷键一览

| 快捷键 | 功能 |
| --- | --- |
| `Tab` | 重播当前单词发音 |
| `Esc` | 重置当前单词拼写 |
| `⌘1` – `⌘4` | 切换 专注练习 / 词库与生词 / 文章提词 / 掌握度战报 |
| `⇧⌘R` | 开始今日艾宾浩斯复习 |
| `⌘P` | 打开并打印 A4 默写单 |
| `⌘B` | 本地数据备份与恢复 |
| `⌘S` | 收藏 / 移出当前单词 |
| `⌘→` | 跳过当前单词 |
| `⇧⌘L` | 切换浅色 / 深色主题 |
| `⌘,` | 打开偏好设置 |

## 词库与音效许可说明

内置词库与机械轴采样音源的开源归属与许可详情见：
- `Resources/dicts/NOTICE.md`
- `Resources/dicts/COPYING.txt` (GPL-3.0)
