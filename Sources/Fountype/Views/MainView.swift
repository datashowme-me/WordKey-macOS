import SwiftUI

struct MainView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.colorScheme) private var scheme

    var body: some View {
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
                .frame(minWidth: 780, maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationSplitViewStyle(.balanced)

            // Concept Board Screen 05: Floating ⌘K Command Palette
            if store.isCommandPalettePresented {
                CommandPaletteOverlay()
                    .environmentObject(store)
                    .transition(.opacity)
                    .zIndex(90)
            }

            // Bottom-right Toast Pill
            if !store.toastMessage.isEmpty {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(WKTheme.emeraldDark)
                            Text(store.toastMessage)
                                .font(.system(size: 12.5, weight: .medium))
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
                .allowsHitTesting(false)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(100)
            }
        }
        .animation(.easeOut(duration: 0.18), value: store.isCommandPalettePresented)
        .animation(.spring(response: 0.25, dampingFraction: 0.82), value: store.toastMessage)
        .sheet(isPresented: $store.isOnboardingPresented) {
            OnboardingProfileSheet().environmentObject(store)
        }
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
            // Brand Header + Quick ⌘K trigger
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.04, green: 0.44, blue: 0.37), Color(red: 0.02, green: 0.29, blue: 0.24)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    HStack(spacing: 1) {
                        Text("Aa")
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(red: 0.98, green: 0.97, blue: 0.94))
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Color(red: 0.95, green: 0.72, blue: 0.24))
                            .frame(width: 2.2, height: 12)
                    }
                }
                .frame(width: 30, height: 30)
                .shadow(color: Color.black.opacity(0.14), radius: 2, y: 1)

                VStack(alignment: .leading, spacing: 1) {
                    Text("Fountype 思涌")
                        .font(.system(size: 14, weight: .bold))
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
                                if section == .report && store.isGuidedProfile {
                                    Text("\(store.totalPracticed * 10) pts")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 1)
                                        .background(WKTheme.amber.opacity(0.16))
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
                        store.isSettingsPresented = true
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
                            .fill(WKTheme.amber.opacity(0.18))
                            .frame(width: 30, height: 30)
                        Text(String((store.learnerProfile.studentName.isEmpty ? "学" : store.learnerProfile.studentName).prefix(1)))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(WKTheme.amber)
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
                            .foregroundStyle(WKTheme.amber)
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
