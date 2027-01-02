# Fountype（思涌）macOS 开发规范修正与优化计划

> 对标文档：`macOS开发核对清单_WWDC26.md`（WWDC26 / macOS 27 Golden Gate 规范）
> 目标项目：`Fountype`（原生 Swift + SwiftUI + AppKit + AVFoundation + Swift Charts）
> 制定日期：2027-01-02

---

## 一、优化范围与阶段划分

本计划按 **P0（架构/生命周期/外观必改）→ P1（性能/并发/测试高收益）→ P2（Xcode 27 上架前专项）** 分 5 个阶段推进。其中 Phase 1–4 在当前 Command Line Tools 环境下可 100% 落地并验收；Phase 5 需本机安装完整 Xcode 27 后在发布前执行。

---

## 二、详细任务清单与验收标准

### Phase 1 · P0 生命周期、优雅退出与状态恢复

- [x] **1.1 优雅退出（`⌘Q` 不卡模态 Sheet）**
  - **改动**：为应用主窗口与呈现的 Sheet 设置 `preventsApplicationTerminationWhenModal = false`；在 `AppDelegate.applicationWillTerminate` 中同步 flush 待写入持久化队列，确保按 `⌘Q` 立即、安全退出不丢数据。
  - **涉及文件**：`Sources/Fountype/FountypeApp.swift`、`Sources/Fountype/Views/MainView.swift`、`Sources/Fountype/Engines/PersistenceStore.swift`
  - **验收标准**：打开 A4 默写单 / 数据备份 / 每日计划任意 Sheet 后按 `⌘Q`，应用立即优雅退出且数据无损。
- [x] **1.2 窗口几何记忆、键视图循环与完整 UI 状态恢复**
  - **改动**：通过窗口配置桥接启用 `window.setFrameAutosaveName("FountypeMainWindow")`、`window.isRestorable = true`、`window.autorecalculatesKeyViewLoop = true`；在 `PersistedState` 中持久化 `activeSection`、`practiceMode`、`activeDictId`、`globalIndex`，重启后准确恢复上次页面、模式与单词位置。
  - **涉及文件**：`Sources/Fountype/Engines/PersistenceStore.swift`、`Sources/Fountype/ViewModels/AppStore.swift`、`Sources/Fountype/Views/MainView.swift`
  - **验收标准**：切换至词库/战报页或调整窗口尺寸后退出重启，窗口位置与上次所在视图/词表进度完整还原。
- [x] **1.3 偏好设置升级为原生 SwiftUI `Settings` Scene**
  - **改动**：在 `FountypeApp.swift` 中使用标准 `Settings { SettingsView() }` 场景，配合 macOS 原生 `⌘,` 菜单行为；侧边栏与 `⌘K` 命令面板通过 `openSettings` 打开独立原生设置窗口。
  - **涉及文件**：`Sources/Fountype/FountypeApp.swift`、`Sources/Fountype/Views/MainView.swift`、`Sources/Fountype/Views/SettingsView.swift`、`Sources/Fountype/Views/CommandPaletteOverlay.swift`
  - **验收标准**：按 `⌘,` 或点击「偏好设置」弹出标准独立 macOS 设置窗口，不再以阻塞式 Sheet 覆盖主窗口。

---

### Phase 2 · P0 macOS 27 外观适配与非阻塞引导

- [x] **2.1 窗口非活跃态视觉区分（`@Environment(\.appearsActive)`）**
  - **改动**：在 `WKTheme` 增加活跃/非活跃态强调色辅助方法，在 `PracticeView`、`KeyboardFingerGuideView`、`MainView`、`LibraryView` 中接入 `@Environment(\.appearsActive)`；窗口切至后台时自动柔化强调色与键帽高亮。
  - **涉及文件**：`Sources/Fountype/Views/Theme.swift`、`Sources/Fountype/Views/PracticeView.swift`、`Sources/Fountype/Views/KeyboardFingerGuideView.swift`、`Sources/Fountype/Views/MainView.swift`
  - **验收标准**：点击其他应用使 Fountype 失焦后，窗口内青玉绿强调色与键帽激活态明显柔和，重新聚焦后恢复。
- [x] **2.2 接入原生 `.toolbar` 与关键操作 `titleAndIcon` 策略**
  - **改动**：将核心导航/词库切换/快捷操作接入 SwiftUI 原生 `.toolbar`，对高频关键入口显式声明 `.labelStyle(.titleAndIcon)`，使其在 macOS 27 自动融入 Liquid Glass 工具栏并在窄窗口下优雅收纳。
  - **涉及文件**：`Sources/Fountype/Views/MainView.swift`、`Sources/Fountype/Views/PracticeView.swift`
  - **验收标准**：主窗口顶部工具栏与侧边栏平滑衔接，缩放至最小宽度（`1040×680`）无按钮裁切或重叠。
- [x] **2.3 移除首次启动强制模态引导墙**
  - **改动**：取消首次启动 0.35s 后强制弹出 `OnboardingProfileSheet`；改为练习区顶部轻量、可一键切换/关闭的非阻塞横幅（Focus / Guided），完整双模式预览页仍保留在设置与 `⌘K` 菜单中。
  - **涉及文件**：`Sources/Fountype/ViewModels/AppStore.swift`、`Sources/Fountype/Views/PracticeView.swift`
  - **验收标准**：清空本地配置首次启动后直接进入可立即打字的练习界面，零模态打断。
- [x] **2.4 嵌套容器同心圆角规范化 + `Info.plist` 观察声明**
  - **改动**：统一卡片与嵌套子容器的同心圆角关系（外层 `14pt` / 内层 `ContainerRelativeShape` 或递减圆角），并在 `Info.plist` 中声明 `NSObservationTrackingEnabled = true`。
  - **涉及文件**：`Sources/Fountype/Views/Theme.swift`、`scripts/build_app.sh`
  - **验收标准**：卡片内嵌元素圆角与外框曲率自然同心，无生硬直角或过圆错位。

---

### Phase 3 · P1 `@Observable` 架构升级与零主线程阻塞 IO

- [x] **3.1 `AppStore` 全面迁移至 Swift `@Observable`**
  - **改动**：将 `AppStore` 从旧版 `ObservableObject` + 25 个 `@Published` 迁移至 `import Observation` 的 `@Observable`，入口改用 `@State` + `.environment(store)`，视图改用 `@Environment(AppStore.self)` 与按需 `@Bindable`。
  - **涉及文件**：`Sources/Fountype/ViewModels/AppStore.swift`、`Sources/Fountype/FountypeApp.swift` 及所有 `Views/*.swift`
  - **验收标准**：`grep "ObservableObject|@StateObject" Sources/` 为空；快速连续击键时仅局部视图更新。
- [x] **3.2 消除主线程同步文件 IO（防卡顿/Hang）**
  - **改动**：
    - `PersistenceStore.save` 改为后台串行队列 + `300ms` 防抖异步落盘，退出时同步 `flush()`。
    - `SoundManager` 磁盘缓存读取与解码全部在后台任务执行。
    - `DataBackupSheet` 与 `ExtractorView` 文件导入改为异步 `Task.detached` 读取，避免大文件卡主线程。
  - **涉及文件**：`Sources/Fountype/Engines/PersistenceStore.swift`、`Sources/Fountype/Engines/SoundManager.swift`、`Sources/Fountype/Views/DataBackupSheet.swift`、`Sources/Fountype/Views/ExtractorView.swift`
  - **验收标准**：主线程无任何高频 `Data(contentsOf:)` / `data.write` 同步磁盘调用。
- [x] **3.3 接入 `OSSignposter` 关键路径性能埋点**
  - **改动**：在 `DictionaryEngine`（词库 JSON 解析、文章提词）与 `SoundManager`（机械轴 PCM 预解码）加入 `os.OSSignposter` interval 埋点，便于 Release 包直接用 Instruments 27 Points of Interest / Hangs 定位耗时。
  - **涉及文件**：`Sources/Fountype/Engines/DictionaryEngine.swift`、`Sources/Fountype/Engines/SoundManager.swift`
  - **验收标准**：Release 编译零警告，关键 IO 与解析路径均有清晰 `OSSignposter` 区间标记。

---

### Phase 4 · P1 自主性 Undo、系统智能、诊断与单元测试

- [x] **4.1 删除生词本词条支持一键撤销 & `⌘Z` Undo**
  - **改动**：`AppStore.removeNotebookWord` 缓存最近删除词条与原索引，接入 `UndoManager`（支持 `⌘Z`）并在底部 Toast 提供可点击「撤销」按钮（5 秒有效期）。
  - **涉及文件**：`Sources/Fountype/ViewModels/AppStore.swift`、`Sources/Fountype/Views/MainView.swift`、`Sources/Fountype/Views/LibraryView.swift`
  - **验收标准**：删除任意生词后，点击 Toast「撤销」或按 `⌘Z` 可原位完整恢复该词条与艾宾浩斯进度。
- [x] **4.2 接入 `CoreSpotlight` 语义索引与 `AppIntents` 快捷指令**
  - **改动**：新增 `SpotlightIndexer.swift` 将生词本同步至 macOS Spotlight（`⌘Space` 搜词直达 Fountype 默写）；新增 `FountypeIntents.swift` 暴露「开始今日艾宾浩斯复习」「查询复习进度」「打开指定离线词库」三大系统意图与 `AppShortcutsProvider`。
  - **涉及文件**：`Sources/Fountype/Engines/SpotlightIndexer.swift`、`Sources/Fountype/Engines/FountypeIntents.swift`、`Sources/Fountype/Views/MainView.swift`
- [x] **4.3 接入 Apple 端侧 `FoundationModels` + 优雅降级 + Guided 儿童安全护栏**
  - **改动**：新增 `OnDeviceIntelligence.swift`（`@available(macOS 26.0, *)` 优先调用端侧 `SystemLanguageModel` 免 Key 本地生成语境释义，旧系统/不支持地区自动降级 BYOK 或离线词典）；Guided 学生模式默认阻断第三方 BYOK 联网调用，需家长在设置中显式解锁。
  - **涉及文件**：`Sources/Fountype/Engines/OnDeviceIntelligence.swift`、`Sources/Fountype/ViewModels/AppStore.swift`、`Sources/Fountype/Views/SettingsView.swift`
- [x] **4.4 接入 `MetricKit` 性能与崩溃诊断订阅**
  - **改动**：新增 `DiagnosticsMonitor.swift` 在应用启动时订阅 `MXMetricManager.shared`，将性能/挂起/崩溃诊断快照落盘至 `~/Library/Application Support/Fountype/diagnostics/`（自动轮转保留最近 10 份）。
  - **涉及文件**：`Sources/Fountype/Engines/DiagnosticsMonitor.swift`、`Sources/Fountype/FountypeApp.swift`
- [x] **4.5 补齐 Swift Testing 核心引擎单元测试（`Tests/FountypeTests/`）**
  - **改动**：基于 Apple `Testing` 框架覆盖 `MasteryEngine`、`RetentionEngine`、`DictionaryEngine`、`FingerMap`、`SpotlightIndexer`、`OnDeviceIntelligence` 与儿童安全默认策略，共 10 项单元测试。
  - **涉及文件**：`Package.swift`、`Tests/FountypeTests/FountypeEngineTests.swift`、`scripts/run_tests.sh`
  - **验收标准**：`./scripts/run_tests.sh` 10/10 全部通过。
- [x] **4.6 Release 模式性能基准压测与 5 项核心热点优化**
  - **改动**：新增 `./scripts/benchmark.sh`（Release `-O` 全链路压测）；优化 `AppStore`（`orderedWords` 施瓦茨变换+版本号缓存、`deckProgress` 单遍聚合缓存、`dueWords`/`streakSummary`/`masteryDashboard`/生词本 O(1) 哈希集合缓存、空闲自动停转 `clockTimer`）；优化 `DictionaryEngine`（全 UTF-8 零正则词头校验、零正则词性拆解与文章分词）；优化 `SoundManager`（`AVAudioEngine` 懒启动 + 8 秒空闲自动休眠、锁保护 `pcmBuffers`、`bestSystemVoice` 缓存）；优化 `PersistenceStore`（紧凑 JSON 体积减少 30% + `FOUNTYPE_STATE_DIR` 测试隔离）；优化 `MenuBarBurstView`（移除空转 `Timer.publish`，改用条件 `.task(id:)`）。
  - **实测对比（Release arm64）**：`Oxford5000` 冷加载 `95.96 ms -> 31.31 ms`；15 套词库冷加载 `464.02 ms -> 162.19 ms`；5,000 词 A-Z 按键热路径 P50 `231.75 ms -> 0.002 ms`（Max `275.56 ms -> 0.290 ms`）；5,000 词乱序按键 P50 `13.13 ms -> 0.002 ms`；15 词库进度渲染 `35.54 ms -> 0.320 ms`；总压测耗时 `50.34 s -> 0.275 s`。
  - **涉及文件**：`Sources/Fountype/ViewModels/AppStore.swift`、`Sources/Fountype/Engines/DictionaryEngine.swift`、`Sources/Fountype/Engines/SoundManager.swift`、`Sources/Fountype/Engines/PersistenceStore.swift`、`Sources/Fountype/Views/MenuBarBurstView.swift`、`Tests/FountypeTests/FountypePerformanceBenchmarkTests.swift`、`scripts/benchmark.sh`

---

### Phase 5 · P2 Xcode 27 / macOS 27 + iPadOS 27 双端上架专项

- [x] **5.1 使用 Xcode 27.3 + macOS 27.3 / iPadOS 27.3 SDK 全量编译回归**：新增 `project.yml`（XcodeGen）生成多平台 `Fountype.xcodeproj`（含 `AppIcon.appiconset`、`PrivacyInfo.xcprivacy`、双端 Entitlements、Folder Reference MIT 词库），在 Xcode 27.3 下实测 **macOS 27.3** 与 **iPadOS 27.3 真机（`iphoneos` Release）** 全部编译并通过 `AppIntentsSSUTraining` 与 `validationUtility` 校验；补齐 Guided 模式家长数学验证闸门。
- [ ] **5.2 Icon Composer 多层 Liquid Glass 图标**（可选增强）：重做墨玉绿键帽多层图标，支持浅色/深色/着色/玻璃折射预览。
- [ ] **5.3 WidgetKit 桌面小组件 & `AppIntentsTesting`**（可选增强）：桌面展示今日待复习词数/连击，并补充 Xcode 27 `AppIntentsTesting` 自动化测试。
