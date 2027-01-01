import SwiftUI

enum WKTheme {
    static let emerald = Color(red: 0.02, green: 0.59, blue: 0.41)       // #059669
    static let emeraldDark = Color(red: 0.06, green: 0.73, blue: 0.51)   // #10B981
    static let activeBlue = Color(red: 0.15, green: 0.39, blue: 0.92)    // #2563EB
    static let amber = Color(red: 0.85, green: 0.47, blue: 0.02)         // #D97706
    static let crimson = Color(red: 0.86, green: 0.15, blue: 0.15)       // #DC2626

    static func canvas(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.043, green: 0.067, blue: 0.09)    // #0B1117
            : Color(red: 0.98, green: 0.976, blue: 0.965)    // #FAF9F6
    }

    static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.075, green: 0.106, blue: 0.149)   // #131B26
            : Color.white
    }

    static func subtleSurface(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.102, green: 0.141, blue: 0.196)   // #1A2432
            : Color(red: 0.953, green: 0.949, blue: 0.933)   // #F3F2EE
    }

    static func border(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.09)
            : Color(red: 0.886, green: 0.878, blue: 0.847)   // #E2E0D8
    }

    static func ink(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.97, green: 0.98, blue: 0.99) : Color(red: 0.06, green: 0.09, blue: 0.16)
    }

    static func muted(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.58, green: 0.64, blue: 0.72) : Color(red: 0.39, green: 0.45, blue: 0.55)
    }

    static func accent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? emeraldDark : emerald
    }

    static func wordFont(_ style: WordFontStyle, size: CGFloat) -> Font {
        switch style {
        case .serif:
            return .system(size: size, weight: .bold, design: .serif)
        case .humanist:
            return .system(size: size, weight: .bold, design: .default)
        case .rounded:
            return .system(size: size, weight: .bold, design: .rounded)
        case .mono:
            return .system(size: size, weight: .bold, design: .monospaced)
        }
    }
}

struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let offset = sin(animatableData * .pi * 4) * 6
        return ProjectionTransform(CGAffineTransform(translationX: offset, y: 0))
    }
}

struct WKCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(WKTheme.surface(scheme))
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(WKTheme.border(scheme), lineWidth: 1)
            )
    }
}

extension View {
    func wkCard(padding: CGFloat = 16, cornerRadius: CGFloat = 14) -> some View {
        modifier(WKCardModifier(padding: padding, cornerRadius: cornerRadius))
    }
}
