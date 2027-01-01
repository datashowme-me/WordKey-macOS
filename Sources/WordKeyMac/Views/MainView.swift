import SwiftUI

struct MainView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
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
                .frame(minWidth: 780, maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationSplitViewStyle(.balanced)

            // Toast Notification Pill
            if !store.toastMessage.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(WKTheme.emeraldDark)
                    Text(store.toastMessage)
                        .font(.system(size: 12.5, weight: .medium))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(scheme == .dark ? Color(red: 0.96, green: 0.97, blue: 0.99) : Color(red: 0.08, green: 0.11, blue: 0.16))
                .foregroundStyle(scheme == .dark ? Color(red: 0.06, green: 0.09, blue: 0.16) : Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: Color.black.opacity(0.18), radius: 12, y: 4)
                .padding(20)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.25, dampingFraction: 0.82), value: store.toastMessage)
        .sheet(isPresented: $store.isSettingsPresented) {
            SettingsView().environmentObject(store)
        }
        .sheet(isPresented: $store.isWorksheetPresented) {
            A4WorksheetSheet().environmentObject(store)
        }
        .sheet(isPresented: $store.isBackupPresented) {
            DataBackupSheet().environmentObject(store)
        }
        .sheet(isPresented: $store.isDailyPlanPresented) {
            DailyReviewPlanSheet().environmentObject(store)
        }
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            // Brand Header
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.03, green: 0.42, blue: 0.30), Color(red: 0.02, green: 0.28, blue: 0.20)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    HStack(spacing: 1) {
                        Text("Aa")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(red: 0.98, green: 0.97, blue: 0.94))
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Color(red: 0.95, green: 0.72, blue: 0.24))
                            .frame(width: 2.2, height: 13)
                    }
                }
                .frame(width: 32, height: 32)
                .shadow(color: Color.black.opacity(0.15), radius: 2, y: 1)

                VStack(alignment: .leading, spacing: 1) {
                    Text("WordKey 词键")
                        .font(.system(size: 14.5, weight: .bold))
                    Text("macOS 原生版")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 14)

            List(selection: $store.activeSection) {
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
                                        .background(WKTheme.amber.opacity(0.18))
                                        .foregroundStyle(WKTheme.amber)
                                        .clipShape(Capsule())
                                }
                            }
                        } icon: {
                            Image(systemName: section.systemImage)
                        }
                        .tag(section)
                    }
                }

                Section("快捷工具") {
                    Button {
                        store.startEbbinghausReview()
                    } label: {
                        Label("今日艾宾浩斯复习", systemImage: "brain.head.profile")
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.isWorksheetPresented = true
                    } label: {
                        Label("打印 A4 默写单", systemImage: "printer")
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.isBackupPresented = true
                    } label: {
                        Label("数据备份与恢复", systemImage: "externaldrive.badge.timemachine")
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.isSettingsPresented = true
                    } label: {
                        Label("偏好设置", systemImage: "gearshape")
                    }
                    .buttonStyle(.plain)
                }
            }
            .listStyle(.sidebar)

            Divider()

            // Bottom Daily Status Summary
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("连续 \(store.streakSummary.currentStreak) 天", systemImage: "flame.fill")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(WKTheme.amber)
                    Spacer()
                    Button {
                        store.toggleTheme()
                    } label: {
                        Image(systemName: store.settings.theme == .dark ? "sun.max.fill" : "moon.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("切换深浅色主题 (⇧⌘L)")
                }

                HStack {
                    Text("今日已拼 \(store.todayPracticedCount) 词")
                    Spacer()
                    Text("真掌握 \(store.masteryDashboard.verifiedMasteredCount) 词")
                }
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)
            }
            .padding(14)
        }
        .navigationSplitViewColumnWidth(min: 205, ideal: 220, max: 260)
    }
}
