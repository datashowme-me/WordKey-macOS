import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            for window in sender.windows {
                window.makeKeyAndOrderFront(nil)
            }
        }
        return true
    }
}

@main
struct WordKeyMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup("WordKey 词键") {
            MainView()
                .environmentObject(store)
                .frame(minWidth: 1040, minHeight: 680)
        }
        .defaultSize(width: 1300, height: 840)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("偏好设置...") {
                    store.isSettingsPresented = true
                }
                .keyboardShortcut(",", modifiers: .command)
            }

            CommandGroup(after: .newItem) {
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

                Button("切换深浅色主题") {
                    store.toggleTheme()
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])
            }
        }

        // Native macOS Menu Bar Status Item
        MenuBarExtra {
            VStack(alignment: .leading, spacing: 6) {
                Text("WordKey 词键 · macOS")
                    .font(.headline)
                Text("今日已拼 \(store.todayPracticedCount) 词 · 连续打卡 \(store.streakSummary.currentStreak) 天")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !store.dueWords.isEmpty {
                    Text("艾宾浩斯今日到期：\(store.dueWords.count) 词")
                        .font(.caption)
                        .foregroundStyle(WKTheme.amber)
                }
                Divider()
                Button("打开主窗口") {
                    NSApp.activate(ignoringOtherApps: true)
                    NSApp.windows.first?.makeKeyAndOrderFront(nil)
                }
                Button("开始今日艾宾浩斯复习") {
                    NSApp.activate(ignoringOtherApps: true)
                    NSApp.windows.first?.makeKeyAndOrderFront(nil)
                    store.startEbbinghausReview()
                }
                Button("打开 15 套离线词库") {
                    NSApp.activate(ignoringOtherApps: true)
                    NSApp.windows.first?.makeKeyAndOrderFront(nil)
                    store.activeSection = .library
                }
                Button("打印 A4 默写单") {
                    NSApp.activate(ignoringOtherApps: true)
                    NSApp.windows.first?.makeKeyAndOrderFront(nil)
                    store.isWorksheetPresented = true
                }
                Divider()
                Button("退出 WordKey") {
                    NSApp.terminate(nil)
                }
            }
            .padding(6)
        } label: {
            HStack(spacing: 3) {
                Image(systemName: "keyboard")
                if !store.dueWords.isEmpty {
                    Text("\(store.dueWords.count)")
                }
            }
        }
    }
}
