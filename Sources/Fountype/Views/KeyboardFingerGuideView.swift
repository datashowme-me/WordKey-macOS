import SwiftUI

struct KeyAnchorPreferenceKey: PreferenceKey {
    static var defaultValue: [String: Anchor<CGRect>] = [:]
    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

/// Dual-profile QWERTY Keyboard:
/// - Focus Profile (Screens 01 & 02): calm monochrome matte keycaps with minimal teal highlight
/// - Guided Profile (Screen 04): soft pastel 10-finger zones, "Press X" keycall badge, Bezier travel arc & hand home-row dock
struct KeyboardFingerGuideView: View {
    let targetChar: Character?
    let hasErrorFlash: Bool
    let profile: WorkspaceProfile
    var onKeyTap: ((Character) -> Void)? = nil

    @Environment(\.colorScheme) private var scheme
    @Environment(\.appearsActive) private var appearsActive

    private var targetKey: String {
        targetChar.map { String($0).lowercased() } ?? ""
    }

    private var guidance: KeyGuidance? {
        guard !targetKey.isEmpty else { return nil }
        return FingerMap.guidance(for: targetKey)
    }

    var body: some View {
        if profile == .focus {
            focusKeyboardDeck
        } else {
            guidedKeyboardDeck
        }
    }

    // MARK: - Focus Profile Monochrome Matte Deck (Screens 01 & 02)

    private var focusKeyboardDeck: some View {
        VStack(spacing: 6) {
            ForEach(Array(FingerMap.keyboardRows.enumerated()), id: \.offset) { rowIdx, row in
                HStack(spacing: 5.5) {
                    if rowIdx == 1 { Spacer().frame(width: 10) }
                    if rowIdx == 2 { Spacer().frame(width: 24) }
                    ForEach(row) { keyDef in
                        focusKeycap(for: keyDef)
                    }
                    if rowIdx == 1 { Spacer().frame(width: 4) }
                    if rowIdx == 2 { Spacer().frame(width: 14) }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(
            scheme == .dark
                ? Color(red: 0.10, green: 0.12, blue: 0.14)
                : Color(red: 0.945, green: 0.941, blue: 0.929)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(WKTheme.border(scheme), lineWidth: 1)
        )
    }

    private func focusKeycap(for keyDef: KeyDefinition) -> some View {
        let isTarget = !targetKey.isEmpty && keyDef.key == targetKey
        let w: CGFloat = 46 * keyDef.widthMultiplier
        let h: CGFloat = keyDef.key == " " ? 30 : 38
        let accent = hasErrorFlash ? WKTheme.crimson : WKTheme.accent(scheme, active: appearsActive)

        return ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(isTarget ? accent.opacity(scheme == .dark ? 0.28 : 0.14) : WKTheme.keycap(scheme))
                .shadow(
                    color: Color.black.opacity(scheme == .dark ? 0.28 : 0.05),
                    radius: 1,
                    y: 1.5
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(isTarget ? accent : WKTheme.border(scheme), lineWidth: isTarget ? 1.6 : 0.8)
                )

            if keyDef.isHomeKey {
                VStack {
                    Spacer()
                    Capsule()
                        .fill(isTarget ? accent : WKTheme.muted(scheme).opacity(0.4))
                        .frame(width: 10, height: 1.6)
                        .padding(.bottom, 3.5)
                }
            }

            Text(keyDef.key == " " ? "" : keyDef.display)
                .font(.system(size: 12.5, weight: isTarget ? .bold : .medium, design: .monospaced))
                .foregroundStyle(isTarget ? accent : WKTheme.muted(scheme))
        }
        .frame(width: w, height: h)
        .contentShape(Rectangle())
        .onTapGesture {
            if let ch = keyDef.key.first { onKeyTap?(ch) }
        }
        .animation(.easeOut(duration: 0.14), value: isTarget)
    }

    // MARK: - Guided Profile Pastel 10-Finger Deck (Screen 04)

    private var guidedKeyboardDeck: some View {
        VStack(spacing: 12) {
            // Top Guided Callout Pill (e.g. "Press P · 右手小指上移按 P")
            HStack(spacing: 10) {
                if let g = guidance {
                    HStack(spacing: 6) {
                        Text("Press \(g.key == " " ? "SPACE" : g.key.uppercased())")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3.5)
                            .background(g.finger.color)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())

                        Text("\(g.finger.label) · \(g.moveHint)")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(WKTheme.ink(scheme))
                    }
                } else {
                    Text("十指放回基准键 ASDF · JKL; 准备拼写")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(WKTheme.muted(scheme))
                }
                Spacer()
                HStack(spacing: 8) {
                    legendDot("小指", .pinky)
                    legendDot("无名指", .ring)
                    legendDot("中指", .middle)
                    legendDot("食指", .index)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)

            // Pastel 10-Finger Keyboard Grid + Bezier Travel Arc
            VStack(spacing: 7) {
                ForEach(Array(FingerMap.keyboardRows.enumerated()), id: \.offset) { rowIdx, row in
                    HStack(spacing: 6) {
                        if rowIdx == 1 { Spacer().frame(width: 12) }
                        if rowIdx == 2 { Spacer().frame(width: 28) }
                        ForEach(row) { keyDef in
                            guidedKeycap(for: keyDef)
                        }
                        if rowIdx == 1 { Spacer().frame(width: 4) }
                        if rowIdx == 2 { Spacer().frame(width: 16) }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 6)
            .overlayPreferenceValue(KeyAnchorPreferenceKey.self) { anchors in
                GeometryReader { proxy in
                    if let g = guidance,
                       g.key != g.homeKey,
                       g.key != " ",
                       let fromAnchor = anchors[g.homeKey],
                       let toAnchor = anchors[g.key] {
                        let fromRect = proxy[fromAnchor]
                        let toRect = proxy[toAnchor]
                        let start = CGPoint(x: fromRect.midX, y: fromRect.midY)
                        let end = CGPoint(x: toRect.midX, y: toRect.midY)
                        let mid = CGPoint(x: (start.x + end.x) / 2, y: min(start.y, end.y) - 18)

                        Canvas { ctx, _ in
                            var path = Path()
                            path.move(to: start)
                            path.addQuadCurve(to: end, control: mid)
                            ctx.stroke(
                                path,
                                with: .color(g.finger.color.opacity(0.85)),
                                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [4, 4])
                            )
                            let dot = CGRect(x: start.x - 3.5, y: start.y - 3.5, width: 7, height: 7)
                            ctx.fill(Path(ellipseIn: dot), with: .color(g.finger.color))
                        }
                        .allowsHitTesting(false)
                    }
                }
            }

            Divider()
                .overlay(WKTheme.border(scheme))
                .padding(.horizontal, 16)

            // Left/Right Hand Home Row Dock
            HStack(spacing: 14) {
                handHomeBox(
                    title: "左手基准键",
                    keys: ["A", "S", "D", "F"],
                    activeHome: guidance?.finger.hand == .left ? guidance?.homeKey.uppercased() : nil,
                    accentColor: guidance?.finger.color ?? WKTheme.emerald
                )
                Spacer()
                handHomeBox(
                    title: "右手基准键",
                    keys: ["J", "K", "L", ";"],
                    activeHome: guidance?.finger.hand == .right ? guidance?.homeKey.uppercased() : nil,
                    accentColor: guidance?.finger.color ?? WKTheme.emerald
                )
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
        }
        .background(WKTheme.subtleSurface(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(WKTheme.border(scheme), lineWidth: 1)
        )
    }

    private func guidedKeycap(for keyDef: KeyDefinition) -> some View {
        let isTarget = !targetKey.isEmpty && keyDef.key == targetKey
        let isHomeOrigin = guidance != nil && guidance?.homeKey == keyDef.key && guidance?.key != keyDef.key
        let fingerInfo = FingerMap.fingerInfo(for: keyDef.key)
        let fingerColor = appearsActive ? (fingerInfo?.color ?? WKTheme.muted(scheme)) : WKTheme.muted(scheme)
        let pastelBg = fingerInfo.map { WKTheme.pastelZoneColor($0.finger, scheme: scheme, active: appearsActive) } ?? WKTheme.surface(scheme)
        let w: CGFloat = 50 * keyDef.widthMultiplier
        let h: CGFloat = keyDef.key == " " ? 34 : 42

        return ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(isTarget ? (hasErrorFlash ? WKTheme.crimson : fingerColor) : (keyDef.key == " " ? WKTheme.surface(scheme) : pastelBg))
                .shadow(
                    color: isTarget ? fingerColor.opacity(0.32) : Color.black.opacity(scheme == .dark ? 0.25 : 0.05),
                    radius: isTarget ? 6 : 1,
                    y: 2
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(
                            isTarget ? fingerColor : (isHomeOrigin ? fingerColor : WKTheme.border(scheme)),
                            lineWidth: isHomeOrigin ? 2 : 1
                        )
                )

            if keyDef.isHomeKey {
                VStack {
                    Spacer()
                    Capsule()
                        .fill(isTarget ? Color.white.opacity(0.9) : fingerColor.opacity(0.65))
                        .frame(width: 12, height: 2)
                        .padding(.bottom, 4)
                }
            }

            Text(keyDef.display)
                .font(.system(size: keyDef.key == " " ? 11.5 : 13.5, weight: .bold, design: .rounded))
                .foregroundStyle(isTarget ? Color.white : WKTheme.ink(scheme))
        }
        .frame(width: w, height: h)
        .contentShape(Rectangle())
        .onTapGesture {
            if let ch = keyDef.key.first { onKeyTap?(ch) }
        }
        .scaleEffect(isTarget ? 1.06 : 1.0)
        .animation(.spring(response: 0.2, dampingFraction: 0.72), value: isTarget)
        .anchorPreference(key: KeyAnchorPreferenceKey.self, value: .bounds) { anchor in
            [keyDef.key: anchor]
        }
    }

    private func legendDot(_ title: String, _ finger: FingerType) -> some View {
        HStack(spacing: 4) {
            Circle().fill(finger.color).frame(width: 7, height: 7)
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(WKTheme.muted(scheme))
        }
    }

    private func handHomeBox(title: String, keys: [String], activeHome: String?, accentColor: Color) -> some View {
        let isActive = activeHome != nil
        return HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isActive ? accentColor : WKTheme.muted(scheme))
            HStack(spacing: 5) {
                ForEach(keys, id: \.self) { k in
                    let hit = activeHome == k
                    Text(k)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .frame(width: 24, height: 22)
                        .background(hit ? accentColor : Color.clear)
                        .foregroundStyle(hit ? Color.white : WKTheme.ink(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(isActive ? accentColor.opacity(0.09) : WKTheme.surface(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(isActive ? accentColor.opacity(0.45) : WKTheme.border(scheme), lineWidth: 1)
        )
    }
}
