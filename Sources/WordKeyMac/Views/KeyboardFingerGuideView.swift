import SwiftUI

struct KeyAnchorPreferenceKey: PreferenceKey {
    static var defaultValue: [String: Anchor<CGRect>] = [:]
    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

struct KeyboardFingerGuideView: View {
    let targetChar: Character?
    let hasErrorFlash: Bool

    @Environment(\.colorScheme) private var scheme

    private var targetKey: String {
        targetChar.map { String($0).lowercased() } ?? ""
    }

    private var guidance: KeyGuidance? {
        guard !targetKey.isEmpty else { return nil }
        return FingerMap.guidance(for: targetKey)
    }

    var body: some View {
        VStack(spacing: 12) {
            // Sculpted QWERTY Keyboard Deck
            VStack(spacing: 7) {
                ForEach(Array(FingerMap.keyboardRows.enumerated()), id: \.offset) { rowIdx, row in
                    HStack(spacing: 6) {
                        if rowIdx == 1 { Spacer().frame(width: 12) }
                        if rowIdx == 2 { Spacer().frame(width: 28) }
                        ForEach(row) { keyDef in
                            keycapView(for: keyDef)
                        }
                        if rowIdx == 1 { Spacer().frame(width: 4) }
                        if rowIdx == 2 { Spacer().frame(width: 16) }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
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
                        let mid = CGPoint(
                            x: (start.x + end.x) / 2,
                            y: min(start.y, end.y) - 18
                        )

                        Canvas { ctx, _ in
                            var path = Path()
                            path.move(to: start)
                            path.addQuadCurve(to: end, control: mid)
                            ctx.stroke(
                                path,
                                with: .color(g.finger.color.opacity(0.85)),
                                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [4, 4])
                            )
                            let dotRect = CGRect(x: start.x - 3.5, y: start.y - 3.5, width: 7, height: 7)
                            ctx.fill(Path(ellipseIn: dotRect), with: .color(g.finger.color))
                        }
                        .allowsHitTesting(false)
                    }
                }
            }

            Divider()
                .overlay(WKTheme.border(scheme))
                .padding(.horizontal, 16)

            // Hand Home-Row & Finger Guidance Footer
            HStack(spacing: 16) {
                handHomeBox(
                    title: "左手基准键",
                    keys: ["A", "S", "D", "F"],
                    activeHome: guidance?.finger.hand == .left ? guidance?.homeKey.uppercased() : nil,
                    accentColor: guidance?.finger.color ?? WKTheme.emerald
                )

                Spacer(minLength: 8)

                if let g = guidance {
                    VStack(spacing: 4) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(g.finger.color)
                                .frame(width: 9, height: 9)
                            Text("\(g.finger.label)负责 [\(g.key == " " ? "SPACE" : g.key.uppercased())]")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(WKTheme.ink(scheme))
                        }
                        Text(g.moveHint)
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(g.finger.color)
                    }
                    .frame(minWidth: 200)
                } else {
                    VStack(spacing: 3) {
                        Text("标准十指盲打指法")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(WKTheme.ink(scheme))
                        Text("食指轻放 F · J 基准凸点")
                            .font(.system(size: 11.5))
                            .foregroundStyle(WKTheme.muted(scheme))
                    }
                    .frame(minWidth: 200)
                }

                Spacer(minLength: 8)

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

    private func keycapView(for keyDef: KeyDefinition) -> some View {
        let isTarget = !targetKey.isEmpty && keyDef.key == targetKey
        let isHomeOrigin = guidance != nil && guidance?.homeKey == keyDef.key && guidance?.key != keyDef.key
        let fingerColor = FingerMap.fingerInfo(for: keyDef.key)?.color ?? WKTheme.muted(scheme)
        let baseWidth: CGFloat = 50 * keyDef.widthMultiplier
        let height: CGFloat = keyDef.key == " " ? 34 : 42

        return ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isTarget ? (hasErrorFlash ? WKTheme.crimson : fingerColor) : WKTheme.surface(scheme))
                .shadow(
                    color: isTarget ? fingerColor.opacity(0.35) : Color.black.opacity(scheme == .dark ? 0.35 : 0.08),
                    radius: isTarget ? 6 : 1,
                    x: 0,
                    y: isTarget ? 2 : 2
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(
                            isTarget ? fingerColor : (isHomeOrigin ? fingerColor : WKTheme.border(scheme)),
                            lineWidth: isHomeOrigin ? 2 : 1
                        )
                )

            // Finger-zone top color accent bar
            if !isTarget && keyDef.key != " " {
                VStack {
                    Capsule()
                        .fill(fingerColor.opacity(0.75))
                        .frame(width: 22, height: 2.5)
                        .padding(.top, 4)
                    Spacer()
                }
            }

            // Tactile home-row nub for F and J
            if keyDef.isHomeKey {
                VStack {
                    Spacer()
                    Capsule()
                        .fill(isTarget ? Color.white.opacity(0.85) : WKTheme.muted(scheme).opacity(0.55))
                        .frame(width: 12, height: 2)
                        .padding(.bottom, 4)
                }
            }

            Text(keyDef.display)
                .font(.system(size: keyDef.key == " " ? 11.5 : 13.5, weight: .bold, design: .monospaced))
                .foregroundStyle(isTarget ? Color.white : WKTheme.ink(scheme))
        }
        .frame(width: baseWidth, height: height)
        .scaleEffect(isTarget ? 1.05 : 1.0)
        .animation(.spring(response: 0.2, dampingFraction: 0.7), value: isTarget)
        .anchorPreference(key: KeyAnchorPreferenceKey.self, value: .bounds) { anchor in
            [keyDef.key: anchor]
        }
    }

    private func handHomeBox(title: String, keys: [String], activeHome: String?, accentColor: Color) -> some View {
        let isActive = activeHome != nil
        return VStack(spacing: 5) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isActive ? accentColor : WKTheme.muted(scheme))
            HStack(spacing: 6) {
                ForEach(keys, id: \.self) { k in
                    let hit = activeHome == k
                    Text(k)
                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        .frame(width: 24, height: 22)
                        .background(hit ? accentColor : Color.clear)
                        .foregroundStyle(hit ? Color.white : WKTheme.ink(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(isActive ? accentColor.opacity(0.09) : WKTheme.surface(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(isActive ? accentColor.opacity(0.45) : WKTheme.border(scheme), lineWidth: 1)
        )
    }
}
