import SwiftUI

struct OnboardingProfileSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    @State private var selectedProfile: WorkspaceProfile = .focus

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Text("选择你的工作区模式")
                    .font(.system(size: 23, weight: .bold))
                    .foregroundStyle(WKTheme.ink(scheme))
                Text("同一套 15 词库与艾宾浩斯内核，两种专属界面体验，随时可在偏好设置或 ⌘K 中切换。")
                    .font(.system(size: 13))
                    .foregroundStyle(WKTheme.muted(scheme))
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 8)

            HStack(spacing: 16) {
                profileCard(
                    profile: .focus,
                    accentTint: WKTheme.accent(scheme),
                    highlights: ["暖纸浅色 / 深墨暗色", "克制单色键帽 · 零干扰", "⌘K 全局命令面板"]
                )
                profileCard(
                    profile: .guided,
                    accentTint: WKTheme.amber,
                    highlights: ["柔和马卡龙十指分区键盘", "浮标按键提示 + 星标打卡", "音节拆分 · 适合学生与家长"]
                )
            }

            HStack {
                Button("暂不选择") {
                    store.settings.hasCompletedOnboarding = true
                    store.isOnboardingPresented = false
                    store.persistState()
                    dismiss()
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Spacer()

                Button {
                    store.selectWorkspaceProfile(selectedProfile, finishOnboarding: true)
                    dismiss()
                } label: {
                    Text("继续使用「\(selectedProfile.title)」")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(WKTheme.emerald)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(28)
        .frame(width: 620)
        .background(WKTheme.canvas(scheme))
        .onAppear {
            selectedProfile = store.settings.workspaceProfile
        }
    }

    private func profileCard(profile: WorkspaceProfile, accentTint: Color, highlights: [String]) -> some View {
        let isSelected = selectedProfile == profile

        return Button {
            withAnimation(.easeInOut(duration: 0.16)) {
                selectedProfile = profile
            }
        } label: {
            VStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(accentTint.opacity(isSelected ? 0.16 : 0.08))
                        .frame(width: 56, height: 56)
                    Image(systemName: profile.symbol)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(accentTint)
                }

                VStack(spacing: 3) {
                    Text(profile.title)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(WKTheme.ink(scheme))
                    Text(profile.subtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(WKTheme.muted(scheme))
                }

                Text(profile.description)
                    .font(.system(size: 12))
                    .foregroundStyle(WKTheme.muted(scheme))
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .frame(minHeight: 46)

                VStack(alignment: .leading, spacing: 5) {
                    ForEach(highlights, id: \.self) { h in
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(accentTint)
                            Text(h)
                                .font(.system(size: 11.5))
                                .foregroundStyle(WKTheme.ink(scheme).opacity(0.85))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(WKTheme.surface(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? accentTint : WKTheme.border(scheme), lineWidth: isSelected ? 2 : 1)
            )
            .shadow(color: isSelected ? accentTint.opacity(0.14) : Color.clear, radius: 12, y: 4)
        }
        .buttonStyle(.plain)
    }
}
