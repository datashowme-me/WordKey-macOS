import SwiftUI

enum WKTheme {
    // Concept Board v3 Refined Botanical Teal & Editorial Palette
    static let emerald = Color(red: 0.055, green: 0.478, blue: 0.427)     // #0E7A6D (Calm Teal)
    static let emeraldDark = Color(red: 0.165, green: 0.678, blue: 0.588) // #2AAD96 (Luminous Teal on Dark Ink)
    static let activeBlue = Color(red: 0.145, green: 0.451, blue: 0.859)  // #2573DB
    static let amber = Color(red: 0.835, green: 0.502, blue: 0.118)       // #D5801E
    static let crimson = Color(red: 0.824, green: 0.204, blue: 0.220)     // #D23438

    static func canvas(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.067, green: 0.082, blue: 0.094)   // #111518 Deep Ink
            : Color(red: 0.976, green: 0.973, blue: 0.961)   // #F9F8F5 Light Paper
    }

    static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.094, green: 0.114, blue: 0.129)   // #181D21
            : Color.white
    }

    static func subtleSurface(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.125, green: 0.149, blue: 0.169)   // #20262B
            : Color(red: 0.945, green: 0.941, blue: 0.925)   // #F1F0EC
    }

    static func keycap(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.149, green: 0.176, blue: 0.200)   // #262D33
            : Color.white
    }

    static func border(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.085)
            : Color(red: 0.882, green: 0.875, blue: 0.847)   // #E1DFD8
    }

    static func ink(_ scheme: ColorScheme, active: Bool = true) -> Color {
        let base = scheme == .dark
            ? Color(red: 0.945, green: 0.953, blue: 0.961)
            : Color(red: 0.098, green: 0.125, blue: 0.157)
        return active ? base : base.opacity(0.68)
    }

    static func muted(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.561, green: 0.616, blue: 0.671)
            : Color(red: 0.427, green: 0.467, blue: 0.518)
    }

    /// Respects macOS 27 window inactive visual distinction (`appearsActive`).
    static func accent(_ scheme: ColorScheme, active: Bool = true) -> Color {
        let base = scheme == .dark ? emeraldDark : emerald
        return active ? base : muted(scheme).opacity(0.75)
    }

    /// Computes concentric inner corner radius to stay visually harmonious with outer containers.
    static func concentricRadius(outer: CGFloat, inset: CGFloat, minRadius: CGFloat = 6) -> CGFloat {
        max(minRadius, outer - inset)
    }

    static func pastelZoneColor(_ finger: FingerType, scheme: ColorScheme, active: Bool = true) -> Color {
        let baseOpacity = scheme == .dark ? 0.26 : 0.22
        let opacity = active ? baseOpacity : baseOpacity * 0.45
        switch finger {
        case .pinky: return Color(red: 0.93, green: 0.36, blue: 0.47).opacity(opacity)
        case .ring: return Color(red: 0.95, green: 0.66, blue: 0.25).opacity(opacity)
        case .middle: return Color(red: 0.22, green: 0.76, blue: 0.58).opacity(opacity)
        case .index: return Color(red: 0.29, green: 0.58, blue: 0.95).opacity(opacity)
        case .thumb: return Color(red: 0.62, green: 0.47, blue: 0.94).opacity(opacity)
        }
    }

    static func wordFont(_ style: WordFontStyle, size: CGFloat, profile: WorkspaceProfile = .focus) -> Font {
        if profile == .guided && style == .serif {
            return .system(size: size, weight: .bold, design: .rounded)
        }
        switch style {
        case .serif:
            return .system(size: size, weight: .medium, design: .serif)
        case .humanist:
            return .system(size: size, weight: .medium, design: .default)
        case .rounded:
            return .system(size: size, weight: .bold, design: .rounded)
        case .mono:
            return .system(size: size, weight: .semibold, design: .monospaced)
        }
    }
}

struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let offset = sin(animatableData * .pi * 4) * 5.5
        return ProjectionTransform(CGAffineTransform(translationX: offset, y: 0))
    }
}

struct WKCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.appearsActive) private var appearsActive
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(WKTheme.surface(scheme))
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(WKTheme.border(scheme).opacity(appearsActive ? 1.0 : 0.65), lineWidth: 1)
            )
    }
}

extension View {
    func wkCard(padding: CGFloat = 16, cornerRadius: CGFloat = 14) -> some View {
        modifier(WKCardModifier(padding: padding, cornerRadius: cornerRadius))
    }
}

#if !os(macOS)
extension EnvironmentValues {
    /// Cross-platform fallback so views using macOS's `appearsActive` compile cleanly on iPadOS.
    var appearsActive: Bool { true }
}
#endif
