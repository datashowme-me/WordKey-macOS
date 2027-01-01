import SwiftUI

struct DailyReviewPlanSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("今日 10 分钟学习计划")
                        .font(.system(size: 19, weight: .bold))
                    Text("科学结合艾宾浩斯遗忘曲线，优先消灭到期错词")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 28))
                    .foregroundStyle(WKTheme.emerald)
            }

            HStack(spacing: 12) {
                planStat(title: "今日到期复习", value: "\(store.dueWords.count) 词", tint: store.dueWords.isEmpty ? WKTheme.emerald : WKTheme.amber)
                planStat(title: "连续打卡", value: "\(store.streakSummary.currentStreak) 天", tint: WKTheme.activeBlue)
                planStat(title: "今日已完成", value: "\(store.todayPracticedCount) 词", tint: WKTheme.emerald)
            }

            if !store.dueWords.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("优先待复习词汇预览：")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)

                    HStack(spacing: 6) {
                        ForEach(store.dueWords.prefix(6)) { item in
                            Text(item.word)
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(WKTheme.amber.opacity(0.12))
                                .foregroundStyle(WKTheme.amber)
                                .clipShape(Capsule())
                        }
                        if store.dueWords.count > 6 {
                            Text("+\(store.dueWords.count - 6)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Divider()

            HStack {
                Button("今日不再提示") {
                    store.dismissDailyPlanForToday()
                    dismiss()
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)

                Spacer()

                Button("继续词库练习") {
                    store.dismissDailyPlanForToday()
                    dismiss()
                }
                .buttonStyle(.bordered)

                Button {
                    store.dismissDailyPlanForToday()
                    dismiss()
                    store.startEbbinghausReview()
                } label: {
                    Label("立即开始艾宾浩斯复习", systemImage: "play.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(WKTheme.emerald)
            }
        }
        .padding(24)
        .frame(width: 480)
    }

    private func planStat(title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
