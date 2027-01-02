import SwiftUI
import Charts
import UniformTypeIdentifiers

/// Concept Board Screen 09: ReportView · Swiss Editorial KPI Row & Dual-Line Retention Analytics
struct ReportView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) private var scheme

    @State private var isExportingPNG: Bool = false
    @State private var exportPNGDoc: FountypeExportDocument? = nil
    @State private var exportPNGFilename: String = "fountype-report.png"

    private var dashboard: MasteryDashboard { store.masteryDashboard }
    private var streak: StreakSummary { store.streakSummary }

    var body: some View {
        ZStack {
            WKTheme.canvas(scheme).ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerRow
                    kpiStrip
                    dualLineAnalyticsCard
                    HStack(alignment: .top, spacing: 18) {
                        learnerProfileCard.frame(maxWidth: .infinity)
                        reportCardPreview.frame(maxWidth: .infinity)
                    }
                    badgesSection
                }
                .padding(24)
                .frame(maxWidth: 1120)
                .frame(maxWidth: .infinity)
            }
        }
        .fileExporter(
            isPresented: $isExportingPNG,
            document: exportPNGDoc,
            contentType: .png,
            defaultFilename: exportPNGFilename
        ) { result in
            if case .success = result {
                store.showToast("战报卡片已保存为 PNG 图片")
            }
        }
    }

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("学习掌握度与留存分析")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(WKTheme.ink(scheme))
                Text("近 14 天表现概览 · 基于无提示独立拼写与 7 天延迟回忆")
                    .font(.system(size: 12.5))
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
                }

                Button {
                    exportReportCardPNG()
                } label: {
                    Label("导出 PNG 战报", systemImage: "square.and.arrow.up")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(WKTheme.emerald)
            }
        }
    }

    // Screen 09: 4-Column Clean KPI Strip with Subtle Pill Badges
    private var kpiStrip: some View {
        HStack(spacing: 14) {
            swissKpiCard(
                label: "真掌握词数",
                value: "\(dashboard.verifiedMasteredCount)",
                badge: "共追踪 \(dashboard.totalTrackedWords)",
                tint: WKTheme.accent(scheme)
            )
            swissKpiCard(
                label: "独立留存 / 正确率",
                value: (dashboard.delayed7dRetentionRate ?? dashboard.independentAccuracy).map { "\($0)%" } ?? "\(store.stats.accuracy)%",
                badge: dashboard.delayed7dRetentionRate != nil ? "7 天延迟验证" : "独立首拼",
                tint: WKTheme.activeBlue
            )
            swissKpiCard(
                label: "连续打卡",
                value: "\(streak.currentStreak) 天",
                badge: streak.currentStreak > 0 ? "进行中" : "待开始",
                tint: WKTheme.amber
            )
            swissKpiCard(
                label: "实时速度",
                value: store.stats.wpm > 0 ? "\(store.stats.wpm) wpm" : "—",
                badge: "今日 \(store.todayPracticedCount) 词",
                tint: WKTheme.accent(scheme)
            )
        }
    }

    private func swissKpiCard(label: String, value: String, badge: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(WKTheme.muted(scheme))
                Spacer()
                Text(badge)
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(tint.opacity(0.12))
                    .foregroundStyle(tint)
                    .clipShape(Capsule())
            }
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(WKTheme.ink(scheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .wkCard(padding: 16, cornerRadius: 13)
    }

    // Screen 09: Clean Dual-Line Swift Chart (Practice / Mastered + Retention Rate)
    private var dualLineAnalyticsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("近 14 天趋势曲线")
                    .font(.system(size: 14.5, weight: .bold))
                Spacer()
                HStack(spacing: 14) {
                    HStack(spacing: 5) {
                        Circle().fill(WKTheme.accent(scheme)).frame(width: 7, height: 7)
                        Text("每日拼写词数").font(.system(size: 11.5)).foregroundStyle(WKTheme.muted(scheme))
                    }
                    HStack(spacing: 5) {
                        Circle().fill(WKTheme.ink(scheme).opacity(0.7)).frame(width: 7, height: 7)
                        Text("正确率 (%)").font(.system(size: 11.5)).foregroundStyle(WKTheme.muted(scheme))
                    }
                }
            }

            Chart(dashboard.trend14Days) { pt in
                AreaMark(
                    x: .value("日期", pt.label),
                    y: .value("词数", pt.wordsPracticed)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [WKTheme.accent(scheme).opacity(0.22), WKTheme.accent(scheme).opacity(0.01)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("日期", pt.label),
                    y: .value("词数", pt.wordsPracticed),
                    series: .value("指标", "每日拼写词数")
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(WKTheme.accent(scheme))
                .lineStyle(StrokeStyle(lineWidth: 2.2))

                if pt.wordsPracticed > 0 {
                    LineMark(
                        x: .value("日期", pt.label),
                        y: .value("正确率", pt.accuracy),
                        series: .value("指标", "正确率")
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(WKTheme.ink(scheme).opacity(0.65))
                    .lineStyle(StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
                }
            }
            .frame(height: 220)
            .chartYAxis {
                AxisMarks(position: .leading)
            }

            Divider().overlay(WKTheme.border(scheme).opacity(0.65))

            HStack {
                Label("累计正确拼写 \(store.totalPracticed) 词 · 活跃 \(streak.activeDays) 天", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(WKTheme.accent(scheme))
                Spacer()
                Text("14 天连续监测")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(WKTheme.muted(scheme))
            }
        }
        .wkCard(padding: 18, cornerRadius: 14)
    }

    private var learnerProfileCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("学习者档案（显示在战报与侧边栏）")
                .font(.system(size: 14.5, weight: .bold))

            VStack(alignment: .leading, spacing: 5) {
                Text("姓名 / 昵称")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(WKTheme.muted(scheme))
                TextField("例如：乐乐 / Alex", text: Binding(
                    get: { store.learnerProfile.studentName },
                    set: { store.learnerProfile.studentName = $0; store.persistState() }
                ))
                .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("年级或备考目标")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(WKTheme.muted(scheme))
                TextField("例如：小学四年级 / IELTS 7.5", text: Binding(
                    get: { store.learnerProfile.gradeLabel },
                    set: { store.learnerProfile.gradeLabel = $0; store.persistState() }
                ))
                .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("家长寄语 / 今日鼓励")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(WKTheme.muted(scheme))
                TextField("例如：每天坚持 10 分钟，拼写越来越稳！", text: Binding(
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
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(WKTheme.emerald.opacity(0.35), lineWidth: 1))
    }

    private var exportableReportCardView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("FOUNTYPE 思涌 · 每日拼写战报")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(red: 0.45, green: 0.90, blue: 0.78))
                    Text(store.learnerProfile.studentName.isEmpty ? "Fountype 学习者" : store.learnerProfile.studentName)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                Text(RetentionEngine.localDateKey())
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.75))
            }

            HStack(spacing: 10) {
                reportStatBox(label: "今日拼写", value: "\(store.todayPracticedCount) 词")
                reportStatBox(label: "正确率", value: "\(store.stats.accuracy)%")
                reportStatBox(label: "连续打卡", value: "\(streak.currentStreak) 天")
                reportStatBox(label: "真掌握", value: "\(dashboard.verifiedMasteredCount) 词")
            }

            HStack {
                Text("当前词库：\(store.deckTitle)")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                if !store.learnerProfile.gradeLabel.isEmpty {
                    Text(store.learnerProfile.gradeLabel)
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2.5)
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
                colors: [Color(red: 0.04, green: 0.14, blue: 0.13), Color(red: 0.04, green: 0.27, blue: 0.23)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }

    private func reportStatBox(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 10.5)).foregroundStyle(.white.opacity(0.7))
            Text(value).font(.system(size: 15.5, weight: .bold, design: .rounded)).foregroundStyle(.white)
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
                .font(.system(size: 14.5, weight: .bold))

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 12)], spacing: 12) {
                ForEach(store.badges) { badge in
                    HStack(spacing: 12) {
                        Image(systemName: badge.symbol)
                            .font(.system(size: 18))
                            .frame(width: 38, height: 38)
                            .background(badge.unlocked ? WKTheme.accent(scheme).opacity(0.15) : WKTheme.subtleSurface(scheme))
                            .foregroundStyle(badge.unlocked ? WKTheme.accent(scheme) : WKTheme.muted(scheme).opacity(0.45))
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
        var pngData: Data?
        #if os(macOS)
        if let nsImage = renderer.nsImage,
           let tiff = nsImage.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff) {
            pngData = rep.representation(using: .png, properties: [:])
        }
        #elseif canImport(UIKit)
        pngData = renderer.uiImage?.pngData()
        #endif
        guard let png = pngData else {
            store.showToast("生成战报图片失败")
            return
        }
        exportPNGFilename = "fountype-report-\(RetentionEngine.localDateKey()).png"
        exportPNGDoc = FountypeExportDocument(data: png)
        isExportingPNG = true
    }
}
