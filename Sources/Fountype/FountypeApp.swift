import SwiftUI
#if os(macOS)
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        DiagnosticsMonitor.shared.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        // WWDC26 P0-4 & P1-3: Flush debounced background persistence synchronously & unregister MetricKit
        PersistenceStore.shared.flush()
        DiagnosticsMonitor.shared.stop()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            for window in sender.windows where window.canBecomeMain {
                window.makeKeyAndOrderFront(nil)
            }
        }
        return true
    }
}
#endif

@main
struct FountypeApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #endif
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = AppStore()

    init() {
        #if !os(macOS)
        DiagnosticsMonitor.shared.start()
        #endif
    }

    var body: some Scene {
        WindowGroup("Fountype · 思涌") {
            MainView()
                .environment(store)
                #if os(macOS)
                .frame(minWidth: 1040, minHeight: 680)
                #endif
                .onChange(of: scenePhase) { _, phase in
                    if phase == .inactive || phase == .background {
                        PersistenceStore.shared.flush()
                    }
                }
        }
        #if os(macOS)
        .defaultSize(width: 1280, height: 820)
        #endif
        .commands {
            #if os(macOS)
            CommandGroup(after: .appSettings) {
                Button("切换工作区模式（专注 / 引导）...") {
                    store.isOnboardingPresented = true
                }
            }
            #endif

            CommandGroup(after: .newItem) {
                Button("命令面板...") {
                    store.isCommandPalettePresented.toggle()
                }
                .keyboardShortcut("k", modifiers: .command)

                Divider()

                Button("打印 A4 默写单...") {
                    store.isWorksheetPresented = true
                }
                .keyboardShortcut("p", modifiers: .command)

                Button("本地数据备份与恢复...") {
                    store.isBackupPresented = true
                }
                .keyboardShortcut("b", modifiers: .command)
            }

            CommandMenu("练习") {
                Button("专注练习") { store.activeSection = .practice }
                    .keyboardShortcut("1", modifiers: .command)
                Button("词库与生词") { store.activeSection = .library }
                    .keyboardShortcut("2", modifiers: .command)
                Button("文章提词") { store.activeSection = .extractor }
                    .keyboardShortcut("3", modifiers: .command)
                Button("掌握度战报") { store.activeSection = .report }
                    .keyboardShortcut("4", modifiers: .command)

                Divider()

                Button("切换练习模式") {
                    store.cyclePracticeMode()
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])

                Button("开始今日艾宾浩斯复习") {
                    store.startEbbinghausReview()
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])

                Button("今日学习计划") {
                    store.isDailyPlanPresented = true
                }
                .keyboardShortcut("d", modifiers: .command)

                Button("跳过当前单词") {
                    store.skipCurrentWord()
                }
                .keyboardShortcut(.rightArrow, modifiers: .command)

                Button("收藏/移出当前单词") {
                    if let w = store.currentWord {
                        store.toggleSaveNotebook(w)
                    }
                }
                .keyboardShortcut("s", modifiers: .command)

                Divider()

                Button("切换暖纸浅色 / 深墨暗色") {
                    store.toggleTheme()
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])
            }
        }

        #if os(macOS)
        // Standard macOS native Settings window (⌘,)
        Settings {
            SettingsView()
                .environment(store)
        }

        // Concept Board Screen 06: Native macOS MenuBarExtra 1-Min Micro Burst Window
        MenuBarExtra {
            MenuBarBurstView()
                .environment(store)
        } label: {
            HStack(spacing: 3) {
                Image(systemName: "keyboard")
                if !store.dueWords.isEmpty {
                    Text("\(store.dueWords.count)")
                }
            }
        }
        .menuBarExtraStyle(.window)
        #endif
    }
}
