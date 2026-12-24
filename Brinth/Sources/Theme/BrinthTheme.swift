import SwiftUI

enum BrinthTheme {
    static func serif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func sans(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static let inkPrimary = Color.white.opacity(0.95)
    static let inkSecondary = Color.white.opacity(0.70)
    static let inkTertiary = Color.white.opacity(0.46)
    static let glassFill = Color.white.opacity(0.10)
    static let glassStroke = Color.white.opacity(0.22)
    static let glassStrongFill = Color.white.opacity(0.16)
}

struct GlassSurfaceModifier: ViewModifier {
    var cornerRadius: CGFloat = 24
    var tint: Color = .clear
    var strokeOpacity: Double = 0.22

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(tint.opacity(0.12))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(strokeOpacity * 1.4),
                                        Color.white.opacity(strokeOpacity * 0.35),
                                        Color.white.opacity(strokeOpacity * 0.8)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.9
                            )
                    }
            }
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 24, tint: Color = .clear, strokeOpacity: Double = 0.22) -> some View {
        modifier(GlassSurfaceModifier(cornerRadius: cornerRadius, tint: tint, strokeOpacity: strokeOpacity))
    }
}
