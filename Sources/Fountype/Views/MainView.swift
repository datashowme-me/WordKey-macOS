import SwiftUI
import CoreSpotlight
#if os(macOS)
import AppKit

/// Configures the host NSWindow for WWDC26 P0 lifecycle compliance:
/// - Graceful quit even when a sheet is presented (`preventsApplicationTerminationWhenModal = false`)
/// - Automatic window frame restoration (`setFrameAutosaveName`, `isRestorable = true`)
/// - Full keyboard navigation loop (`autorecalculatesKeyViewLoop = true`)
private struct WindowLifecycleBridge: NSViewRepresentable {
    let autosaveName: String

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async { [weak view] in
            if let window = view?.window {
                configure(window)
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if let window = nsView.window {
            configure(window)
        }
    }

    private func configure(_ window: NSWindow) {
        window.isRestorable = true
        window.autorecalculatesKeyViewLoop = true
        window.preventsApplicationTerminationWhenModal = false
        if window.frameAutosaveName != autosaveName {
            window.setFrameAutosaveName(autosaveName)
        }
        // Also ensure any currently attached sheet allows graceful ⌘Q termination
        window.attachedSheet?.preventsApplicationTerminationWhenModal = false
    }
}
#endif

struct MainView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) private var scheme
    @Environment(\.appearsActive) private var appearsActive
    #if os(macOS)
    @Environment(\.openSettings) private var openSettings
    #endif
    @Environment(\.undoManager) private var undoManager

    private func presentSettings() {
        #if os(macOS)
        openSettings()
        #else
        store.isSettingsPresented = true
        #endif
    }

    var body: some View {
        @Bindable var bindableStore = store

        ZStack {
            NavigationSplitView {
                sidebar
            } detail: {
                Group {
                    switch store.activeSection {
                    case .practice:
                        PracticeView()
                    case .library:
                        LibraryView()
                    case .extractor:
                        ExtractorView()
                    case .report:
                        ReportView()
                    }
                }
                #if os(macOS)
                .frame(minWidth: 780, maxWidth: .infinity, maxHeight: .infinity)
                #else
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                #endif
            }
            .navigationSplitViewStyle(.balanced)
            #if os(macOS)
            .background(WindowLifecycleBridge(autosaveName: "FountypeMainWindow"))
            #endif
            .preferredColorScheme(store.preferredColorScheme)
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button {
                        store.startEbbinghausReview()
                    } label: {
                        Label(
                            store.dueWords.isEmpty ? "艾宾浩斯复习" : "复习 (\(store.dueWords.count))",
                            systemImage: "brain.head.profile"
                        )
                        .labelStyle(.titleAndIcon)
                    }
                    .help("开始今日艾宾浩斯复习 (⇧⌘R)")

                    Button {
                        store.isWorksheetPresented = true
                    } label: {
                        Label("A4 默写单", systemImage: "printer")
                            .labelStyle(.titleAndIcon)
                    }
                    .help("打开 A4 默写单实时预览与打印 (⌘P)")

                    Button {
                        store.isCommandPalettePresented.toggle()
                    } label: {
                        Label("命令面板", systemImage: "command")
                    }
                    .help("打开全局命令面板 (⌘K)")
                }
            }

            // Concept Board Screen 05: Floating ⌘K Command Palette
            if store.isCommandPalettePresented {
                CommandPaletteOverlay()
                    .transition(.opacity)
                    .zIndex(90)
            }

            // Bottom-right Interactive Toast Pill (with optional 1-click Undo action)
            if !store.toastMessage.isEmpty {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(WKTheme.emeraldDark)
                            Text(store.toastMessage)
                                .font(.system(size: 12.5, weight: .medium))

                            if let actionTitle = store.toastActionTitle {
                                Button(actionTitle) {
                                    store.invokeToastAction()
                                }
                                .buttonStyle(.plain)
                                .font(.system(size: 12, weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(WKTheme.emeraldDark.opacity(0.22))
                                .foregroundStyle(WKTheme.emeraldDark)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(scheme == .dark ? Color(red: 0.96, green: 0.97, blue: 0.99) : Color(red: 0.08, green: 0.11, blue: 0.14))
                        .foregroundStyle(scheme == .dark ? Color(red: 0.06, green: 0.09, blue: 0.14) : Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .shadow(color: Color.black.opacity(0.18), radius: 12, y: 4)
                        .padding(20)
                    }
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(100)
            }
        }
        .animation(.easeOut(duration: 0.18), value: store.isCommandPalettePresented)
        .animation(.spring(response: 0.25, dampingFraction: 0.82), value: store.toastMessage)
        .onAppear {
            store.undoManager = undoManager
        }
        .onChange(of: undoManager) { _, next in
            store.undoManager = next
        }
        .onContinueUserActivity(CSSearchableItemActionType) { activity in
            if let uid = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
               let wordId = SpotlightIndexer.extractWordId(from: uid) {
                FountypeIntentRouter.shared.dispatch(.practiceWordId(wordId))
            }
        }
        .sheet(isPresented: $bindableStore.isOnboardingPresented) {
            OnboardingProfileSheet()
            #if os(macOS)
                .background(WindowLifecycleBridge(autosaveName: "FountypeOnboardingSheet"))
            #endif
        }
        .sheet(isPresented: $bindableStore.isWorksheetPresented) {
            A4WorksheetSheet()
            #if os(macOS)
                .background(WindowLifecycleBridge(autosaveName: "FountypeWorksheetSheet"))
            #endif
        }
        .sheet(isPresented: $bindableStore.isBackupPresented) {
            DataBackupSheet()
            #if os(macOS)
                .background(WindowLifecycleBridge(autosaveName: "FountypeBackupSheet"))
            #endif
        }
        .sheet(isPresented: $bindableStore.isDailyPlanPresented) {
            DailyReviewPlanSheet()
            #if os(macOS)
                .background(WindowLifecycleBridge(autosaveName: "FountypeDailyPlanSheet"))
            #endif
        }
        #if !os(macOS)
        .sheet(isPresented: $bindableStore.isSettingsPresented) {
            NavigationStack {
                SettingsView()
                    .navigationTitle("偏好设置")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("完成") { store.isSettingsPresented = false }
                        }
                    }
            }
        }
        #endif
    }

    private var sidebar: some View {
        @Bindable var bindableStore = store

        return VStack(spacing: 0) {
            // Brand Header
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    WKTheme.accent(scheme, active: appearsActive),
                                    Color(red: 0.02, green: 0.29, blue: 0.24).opacity(appearsActive ? 1.0 : 0.65)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    HStack(spacing: 1) {
                        Text("Aa")
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(red: 0.98, green: 0.97, blue: 0.94))
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Color(red: 0.95, green: 0.72, blue: 0.24).opacity(appearsActive ? 1.0 : 0.6))
                            .frame(width: 2.2, height: 12)
                    }
                }
                .frame(width: 30, height: 30)
                .shadow(color: Color.black.opacity(0.14), radius: 2, y: 1)

                VStack(alignment: .leading, spacing: 1) {
                    Text("Fountype 思涌")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(WKTheme.ink(scheme, active: appearsActive))
                    Text(store.isGuidedProfile ? "引导学习 · 学生模式" : "专注盲打 · 极简模式")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 10)

            // Search / ⌘K Quick Trigger Button
            Button {
                store.isCommandPalettePresented = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                    Text("快速搜索命令...")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("⌘K")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Color.secondary.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.secondary.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.bottom, 8)

            List(selection: Binding<AppSection?>(
                get: { store.activeSection },
                set: { if let next = $0 { store.activeSection = next } }
            )) {
                Section("核心工作区") {
                    ForEach(AppSection.allCases) { section in
                        Label {
                            HStack {
                                Text(section.title)
                                Spacer()
                                if section == .library && !store.dueWords.isEmpty {
                                    Text("\(store.dueWords.count)")
                                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 1)
                                        .background(WKTheme.amber.opacity(appearsActive ? 0.18 : 0.10))
                                        .foregroundStyle(appearsActive ? WKTheme.amber : .secondary)
                                        .clipShape(Capsule())
                                }
                                if section == .report && store.isGuidedProfile {
                                    Text("\(store.totalPracticed * 10) pts")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 1)
                                        .background(WKTheme.amber.opacity(appearsActive ? 0.16 : 0.09))
                                        .foregroundStyle(appearsActive ? WKTheme.amber : .secondary)
                                        .clipShape(Capsule())
                                }
                            }
                        } icon: {
                            Image(systemName: section.systemImage)
                        }
                        .tag(section)
                    }
                }

                Section("快捷操作") {
                    Button {
                        store.startEbbinghausReview()
                    } label: {
                        Label("今日艾宾浩斯复习", systemImage: "brain.head.profile")
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.isWorksheetPresented = true
                    } label: {
                        Label("A4 纸质默写单", systemImage: "printer")
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.isBackupPresented = true
                    } label: {
                        Label("数据备份与恢复", systemImage: "externaldrive.badge.timemachine")
                    }
                    .buttonStyle(.plain)

                    Button {
                        presentSettings()
                    } label: {
                        Label("偏好设置", systemImage: "gearshape")
                    }
                    .buttonStyle(.plain)
                }
            }
            .listStyle(.sidebar)

            Divider()

            // Bottom Profile / Streak Footer (adapts to Focus vs Guided Profile)
            if store.isGuidedProfile {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(WKTheme.amber.opacity(appearsActive ? 0.18 : 0.10))
                            .frame(width: 30, height: 30)
                        Text(String((store.learnerProfile.studentName.isEmpty ? "学" : store.learnerProfile.studentName).prefix(1)))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(appearsActive ? WKTheme.amber : .secondary)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(store.learnerProfile.studentName.isEmpty ? "Fountype 学员" : store.learnerProfile.studentName)
                            .font(.system(size: 12.5, weight: .semibold))
                            .lineLimit(1)
                        let level = max(1, store.totalPracticed / 25 + 1)
                        Text("\(store.learnerProfile.gradeLabel.isEmpty ? "每日启蒙" : store.learnerProfile.gradeLabel) · Lv.\(level)")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Button {
                        store.selectWorkspaceProfile(.focus)
                    } label: {
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("切换至专注盲打模式")
                }
                .padding(12)
            } else {
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Label("连续 \(store.streakSummary.currentStreak) 天", systemImage: "flame.fill")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(appearsActive ? WKTheme.amber : .secondary)
                        Spacer()
                        Button {
                            store.selectWorkspaceProfile(.guided)
                        } label: {
                            Image(systemName: "book.pages")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("切换至引导学习（学生）模式")

                        Button {
                            store.toggleTheme()
                        } label: {
                            Image(systemName: store.settings.theme == .dark ? "sun.max.fill" : "moon.fill")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("切换深浅色主题 (⇧⌘L)")
                    }

                    HStack {
                        Text("今日 \(store.todayPracticedCount) 词")
                        Spacer()
                        Text("真掌握 \(store.masteryDashboard.verifiedMasteredCount) 词")
                    }
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                }
                .padding(13)
            }
        }
        .navigationSplitViewColumnWidth(min: 205, ideal: 222, max: 256)
    }
}
