import SwiftUI
import Charts
import UniformTypeIdentifiers

struct ReportView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.colorScheme) private var scheme

    private var dashboard: MasteryDashboard { store.masteryDashboard }
    private var streak: StreakSummary { store.streakSummary }

    var body: some View {
        ZStack {
            WKTheme.canvas(scheme).ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerRow
                    kpiGrid
                    trendChartCard
                    HStack(alignment: .top, spacing: 18) {
                        learnerProfileCard
                            .frame(maxWidth: .infinity)
                        reportCardPreview
                            .frame(maxWidth: .infinity)
                    }
                    badgesSection
                }
                .padding(24)
                .frame(maxWidth: 1120)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("学习掌握度与家长战报")
                    .font(.system(size: 22, weight: .bold))
                Text("基于无提示独立拼写与 7 天延迟回忆，区分「看着眼熟」与「真正掌握」")
                    .font(.system(size: 13))
                    .foregroundStyle(WKTheme.muted(scheme))
            }
            Spacer()
            HStack(spacing: 10) {
                if !dashboard.delayed7dQueue.isEmpty {
                    Button {
                        store.startDelayed7dTest()
                    } label: {
                        Label("7 天延迟复测 (\(dashboard.delayed7dQueue.count))", systemImage: "clock.arrow.circlepath")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(WKTheme.amber)
                    .controlSize(.regular)
                }

                Button {
                    exportReportCardPNG()
                } label: {
                    Label("导出战报图片 (PNG)", systemImage: "photo.badge.arrow.down")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(WKTheme.emerald)
                .controlSize(.regular)
            }
        }
    }

    private var kpiGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 14)], spacing: 14) {
            kpiCard(
                title: "真掌握认证",
                value: "\(dashboard.verifiedMasteredCount)",
                subtitle: "无提示零错通过 · 共追踪 \(dashboard.totalTrackedWords) 词",
                icon: "checkmark.seal.fill",
                tint: WKTheme.emerald
            )
            kpiCard(
                title: "7 天延迟留存",
                value: dashboard.delayed7dRetentionRate.map { "\($0)%" } ?? "待测验",
                subtitle: dashboard.delayed7dEligibleCount > 0 ? "\(dashboard.delayed7dEligibleCount) 词已满 7 天待验证" : "满 7 天后自动提醒复测",
                icon: "brain.head.profile",
                tint: WKTheme.activeBlue
            )
            kpiCard(
                title: "连续打卡",
                value: "\(streak.currentStreak) 天",
                subtitle: "历史最长 \(streak.longestStreak) 天 · 累计 \(streak.activeDays) 天",
                icon: "flame.fill",
                tint: WKTheme.amber
            )
            kpiCard(
                title: "累计正确拼写",
                value: "\(store.totalPracticed)",
                subtitle: "今日已完成 \(store.todayPracticedCount) 词",
                icon: "keyboard.fill",
                tint: WKTheme.emerald
            )
            kpiCard(
                title: "独立模式正确率",
                value: dashboard.independentAccuracy.map { "\($0)%" } ?? "\(store.stats.accuracy)%",
                subtitle: "默写 / 听写 / 语境 / 测验首拼",
                icon: "target",
                tint: Color.purple
            )
        }
    }

    private func kpiCard(title: String, value: String, subtitle: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(WKTheme.muted(scheme))
                Spacer()
                Image(systemName: icon)
                    .foregroundStyle(tint)
            }
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(WKTheme.ink(scheme))
            Text(subtitle)
                .font(.system(size: 11.5))
                .foregroundStyle(WKTheme.muted(scheme))
                .lineLimit(1)
        }
        .wkCard(padding: 16, cornerRadius: 14)
    }

    private var trendChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("近 14 天每日练习词数与准确率趋势")
                    .font(.system(size: 15, weight: .bold))
                Spacer()
                HStack(spacing: 12) {
                    Label("每日练习词数", systemImage: "square.fill")
                        .font(.system(size: 11.5))
                        .foregroundStyle(WKTheme.emerald)
                    Label("正确率 %", systemImage: "circle.fill")
                        .font(.system(size: 11.5))
                        .foregroundStyle(WKTheme.activeBlue)
                }
            }

            Chart(dashboard.trend14Days) { pt in
                BarMark(
                    x: .value("日期", pt.label),
                    y: .value("练习词数", pt.wordsPracticed)
                )
                .foregroundStyle(WKTheme.emerald.opacity(0.75))
                .cornerRadius(4)

                if pt.wordsPracticed > 0 {
                    LineMark(
                        x: .value("日期", pt.label),
                        y: .value("正确率", Double(pt.accuracy) * 0.5)
                    )
                    .foregroundStyle(WKTheme.activeBlue)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                    .symbol(Circle())
                }
            }
            .frame(height: 210)
            .chartYAxis {
                AxisMarks(position: .leading)
            }
        }
        .wkCard(padding: 18, cornerRadius: 14)
    }

    private var learnerProfileCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("学习者档案（显示在战报卡片中）")
                .font(.system(size: 15, weight: .bold))

            VStack(alignment: .leading, spacing: 6) {
                Text("学习者姓名 / 昵称")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(WKTheme.muted(scheme))
                TextField("例如：乐乐 / Alex", text: Binding(
                    get: { store.learnerProfile.studentName },
                    set: { store.learnerProfile.studentName = $0; store.persistState() }
                ))
                .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("年级或备考目标")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(WKTheme.muted(scheme))
                TextField("例如：小学四年级 / IELTS 备考", text: Binding(
                    get: { store.learnerProfile.gradeLabel },
                    set: { store.learnerProfile.gradeLabel = $0; store.persistState() }
                ))
                .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("家长寄语 / 今日备注")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(WKTheme.muted(scheme))
                TextField("例如：每天坚持 10 分钟，发音和拼写越来越稳！", text: Binding(
                    get: { store.learnerProfile.parentNote },
                    set: { store.learnerProfile.parentNote = $0; store.persistState() }
                ))
                .textFieldStyle(.roundedBorder)
            }
        }
        .wkCard(padding: 18, cornerRadius: 14)
    }

    private var reportCardPreview: some View {
        exportableReportCardView
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(WKTheme.emerald.opacity(0.35), lineWidth: 1.5)
            )
    }

    private var exportableReportCardView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("WORDKEY · 每日拼写战报")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(red: 0.43, green: 0.91, blue: 0.72))
                    Text(store.learnerProfile.studentName.isEmpty ? "WordKey 学习者" : store.learnerProfile.studentName)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                Text(RetentionEngine.localDateKey())
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.75))
            }

            HStack(spacing: 12) {
                reportStatBox(label: "今日拼写", value: "\(store.todayPracticedCount) 词")
                reportStatBox(label: "正确率", value: "\(store.stats.accuracy)%")
                reportStatBox(label: "连续打卡", value: "\(streak.currentStreak) 天")
                reportStatBox(label: "真掌握", value: "\(dashboard.verifiedMasteredCount) 词")
            }

            HStack {
                Text("当前词库：\(store.deckTitle)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                if !store.learnerProfile.gradeLabel.isEmpty {
                    Text(store.learnerProfile.gradeLabel)
                        .font(.system(size: 11.5, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Capsule())
                        .foregroundStyle(.white)
                }
            }

            if !store.learnerProfile.parentNote.isEmpty {
                Text("“\(store.learnerProfile.parentNote)”")
                    .font(.system(size: 12.5))
                    .italic()
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.035, green: 0.14, blue: 0.11),
                    Color(red: 0.025, green: 0.25, blue: 0.18)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }

    private func reportStatBox(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10.5))
                .foregroundStyle(.white.opacity(0.7))
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private var badgesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            let unlocked = store.badges.filter { $0.unlocked }.count
            Text("成就徽章 (\(unlocked) / \(store.badges.count))")
                .font(.system(size: 15, weight: .bold))

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 12)], spacing: 12) {
                ForEach(store.badges) { badge in
                    HStack(spacing: 12) {
                        Image(systemName: badge.symbol)
                            .font(.system(size: 20))
                            .frame(width: 40, height: 40)
                            .background(badge.unlocked ? WKTheme.emerald.opacity(0.15) : WKTheme.subtleSurface(scheme))
                            .foregroundStyle(badge.unlocked ? WKTheme.emerald : WKTheme.muted(scheme).opacity(0.5))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(badge.name)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(badge.unlocked ? WKTheme.ink(scheme) : WKTheme.muted(scheme))
                            Text(badge.desc)
                                .font(.system(size: 11))
                                .foregroundStyle(WKTheme.muted(scheme))
                                .lineLimit(2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .wkCard(padding: 12, cornerRadius: 12)
                    .opacity(badge.unlocked ? 1.0 : 0.65)
                }
            }
        }
    }

    @MainActor
    private func exportReportCardPNG() {
        let renderer = ImageRenderer(content: exportableReportCardView.frame(width: 640))
        renderer.scale = 2.0
        guard let nsImage = renderer.nsImage,
              let tiff = nsImage.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            store.showToast("生成战报图片失败")
            return
        }
        let filename = "wordkey-report-\(RetentionEngine.localDateKey()).png"
        if PersistenceStore.saveDataWithPanel(data: png, defaultName: filename, allowedContentTypes: [.png], title: "保存学习战报卡片") != nil {
            store.showToast("战报卡片已保存为 PNG 图片")
        }
    }
}
