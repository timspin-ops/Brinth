import SwiftUI

struct LivingBreathOrb: View {
    let scale: CGFloat
    let phaseLabel: String
    let subtitle: String
    let isRunning: Bool
    let phaseProgress: Double
    let world: SanctuaryWorld

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                // Ambient outer halo
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                world.accentColor.opacity(0.28),
                                world.secondaryGlow.opacity(0.14),
                                .clear
                            ],
                            center: .center,
                            startRadius: 20,
                            endRadius: 175
                        )
                    )
                    .frame(width: 340, height: 340)
                    .scaleEffect(scale * 1.04)
                    .blur(radius: 18)

                // Floating dust motes / calm particles
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    for i in 0..<18 {
                        let seed = Double(i) * 1.718
                        let angle = t * (0.06 + (Double(i % 5) * 0.015)) + seed
                        let baseR = 92.0 + Double((i * 19) % 72)
                        let radius = baseR * Double(0.84 + scale * 0.22)
                        let x = center.x + cos(angle) * radius
                        let y = center.y + sin(angle) * radius
                        let dotSize = 1.6 + Double(i % 3) * 0.9
                        let alpha = 0.16 + 0.26 * (0.5 + 0.5 * sin(t * 0.9 + seed * 2))
                        let rect = CGRect(x: x - dotSize / 2, y: y - dotSize / 2, width: dotSize, height: dotSize)
                        context.fill(Path(ellipseIn: rect), with: .color(world.accentColor.opacity(alpha)))
                    }
                }
                .frame(width: 340, height: 340)
                .allowsHitTesting(false)

                // Outer refractive glass ring
                Circle()
                    .strokeBorder(
                        AngularGradient(
                            colors: [
                                Color.white.opacity(0.45),
                                world.accentColor.opacity(0.12),
                                Color.white.opacity(0.08),
                                world.accentColor.opacity(0.38),
                                Color.white.opacity(0.45)
                            ],
                            center: .center,
                            angle: .degrees(t * 8)
                        ),
                        lineWidth: 1.2
                    )
                    .frame(width: 248, height: 248)
                    .scaleEffect(scale * 1.06)

                // Active phase arc progress
                if isRunning {
                    Circle()
                        .trim(from: 0, to: CGFloat(phaseProgress))
                        .stroke(
                            world.accentColor.opacity(0.75),
                            style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: 248, height: 248)
                        .scaleEffect(scale * 1.06)
                }

                // Mid frosted glass layer
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.20),
                                world.accentColor.opacity(0.10),
                                world.secondaryGlow.opacity(0.06)
                            ],
                            center: UnitPoint(x: 0.35, y: 0.30),
                            startRadius: 8,
                            endRadius: 115
                        )
                    )
                    .overlay {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.24), lineWidth: 0.9)
                    }
                    .frame(width: 204, height: 204)
                    .scaleEffect(scale)
                    .shadow(color: world.accentColor.opacity(0.22), radius: 28, x: 0, y: 0)

                // Inner pearl core
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.42),
                                world.accentColor.opacity(0.22),
                                Color.white.opacity(0.05)
                            ],
                            center: UnitPoint(x: 0.38, y: 0.32),
                            startRadius: 4,
                            endRadius: 78
                        )
                    )
                    .overlay {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.32), lineWidth: 0.7)
                    }
                    .frame(width: 142, height: 142)
                    .scaleEffect(scale * 0.96)

                // Typography inside the orb
                VStack(spacing: 6) {
                    Text(phaseLabel)
                        .font(BrinthTheme.serif(isRunning ? 28 : 25, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                        .contentTransition(.opacity)
                        .animation(.easeInOut(duration: 0.45), value: phaseLabel)

                    Text(subtitle)
                        .font(BrinthTheme.sans(12, weight: .medium))
                        .tracking(1.4)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)
                }
                .allowsHitTesting(false)
            }
        }
        .frame(height: 330)
    }
}
