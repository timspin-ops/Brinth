import SwiftUI

struct PointCloudBreathView: View {
    let breathScale: CGFloat          // ~0.62 (empty/exhaled) ... ~1.06 (full/inhaled)
    let phase: BreathPhaseKind
    let phaseLabel: String
    let subtitle: String
    let isRunning: Bool
    let phaseProgress: Double
    let world: SanctuaryWorld

    private let dialSize: CGFloat = 286

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            // fill: 0.0 = exhaled/empty/expanded out | 1.0 = inhaled/full/drawn inward!
            let fill = computeFillAmount(t: t)
            let phaseColor = currentPhaseColor()

            VStack(spacing: 24) {
                ZStack {
                    // Ambient luminous core glow — intensifies as you draw breath inward!
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    phaseColor.opacity(0.14 + fill * 0.34),
                                    world.secondaryGlow.opacity(0.08 + (1.0 - fill) * 0.14),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 12,
                                endRadius: dialSize * 0.72
                            )
                        )
                        .frame(width: dialSize * 1.48, height: dialSize * 1.48)
                        .blur(radius: 18)

                    // Sculpted Precision Iris Dial (modern evolution beyond a plain circle!)
                    Canvas { context, size in
                        let center = CGPoint(x: size.width / 2, y: size.height / 2)
                        let baseR = Double(dialSize) * 0.50

                        // 1. Delicate 72-tick horology breath dial around outer perimeter
                        let tickCount = 72
                        for i in 0..<tickCount {
                            let frac = Double(i) / Double(tickCount)
                            let angle = (-90.0 + frac * 360.0) * .pi / 180.0
                            let isLit = isRunning ? (frac <= phaseProgress) : true
                            let isMajor = i.isMultiple(of: 12)
                            let len = isMajor ? 10.0 : (i.isMultiple(of: 3) ? 6.5 : 4.0)
                            let innerR = baseR - (isLit ? 0.0 : 1.0)
                            let outerR = baseR + len

                            var tick = Path()
                            tick.move(to: CGPoint(x: center.x + cos(angle) * innerR, y: center.y + sin(angle) * innerR))
                            tick.addLine(to: CGPoint(x: center.x + cos(angle) * outerR, y: center.y + sin(angle) * outerR))

                            let alpha: Double = isRunning
                                ? (isLit ? 0.90 : 0.14)
                                : (isMajor ? 0.34 : 0.12)
                            context.stroke(
                                tick,
                                with: .color(isLit && isRunning ? phaseColor.opacity(alpha) : Color.white.opacity(alpha)),
                                style: StrokeStyle(lineWidth: isMajor ? 1.8 : 1.1, lineCap: .round)
                            )
                        }

                        // 2. Traveling luminous comet bead on active breath phase
                        if isRunning {
                            let beadAngle = (-90.0 + phaseProgress * 360.0) * .pi / 180.0
                            let bx = center.x + cos(beadAngle) * (baseR + 5.0)
                            let by = center.y + sin(beadAngle) * (baseR + 5.0)
                            let haloRect = CGRect(x: bx - 12, y: by - 12, width: 24, height: 24)
                            context.fill(
                                Path(ellipseIn: haloRect),
                                with: .radialGradient(
                                    Gradient(colors: [phaseColor.opacity(0.65), .clear]),
                                    center: CGPoint(x: bx, y: by),
                                    startRadius: 1,
                                    endRadius: 12
                                )
                            )
                            context.fill(
                                Path(ellipseIn: CGRect(x: bx - 4, y: by - 4, width: 8, height: 8)),
                                with: .color(.white)
                            )
                        }

                        // 3. 3D POINT-CLOUD BREATH FIELD (280+ glowing stardust particles!)
                        // Inhale = draws entire world INWARD into a dense radiant core
                        // Hold   = weightless hovering golden constellation
                        // Exhale = radiates & empties outward into open mist
                        let particleCount = 280
                        let goldenAngle = 2.399963229728653

                        // Core radius contracts when inhaling (dense fullness), expands softly when exhaling (release)
                        let cloudSpread = 1.08 - fill * 0.54
                        let spinSpeed = isRunning ? (0.14 + fill * 0.10) : 0.10
                        let tiltX = 0.36 + sin(t * 0.22) * 0.12

                        for i in 0..<particleCount {
                            let u = Double(i) / Double(particleCount)
                            // Fibonacci sphere distribution
                            let y0 = 1.0 - (u * 2.0)
                            let ringR = sqrt(max(0.0, 1.0 - y0 * y0))
                            let theta = Double(i) * goldenAngle + t * spinSpeed

                            // Layered shell depth so particles feel genuinely 3D
                            let shell = 0.52 + 0.48 * sin(Double(i) * 1.37)
                            let radialBreath = (0.48 + 0.62 * shell) * cloudSpread

                            // Soft organic swirl motion
                            let swirl = sin(t * 0.8 + Double(i) * 0.17) * (0.04 + (1.0 - fill) * 0.08)

                            var x3 = cos(theta + swirl) * ringR * radialBreath
                            let y3 = (y0 * radialBreath)
                            var z3 = sin(theta + swirl) * ringR * radialBreath

                            // Subtle camera tilt around X axis
                            let ry = y3 * cos(tiltX) - z3 * sin(tiltX)
                            let rz = y3 * sin(tiltX) + z3 * cos(tiltX)

                            // Gentle perspective projection
                            let perspective = 1.0 / (1.85 - rz * 0.58)
                            let px = center.x + x3 * (baseR * 1.55) * perspective
                            let py = center.y + ry * (baseR * 1.55) * perspective

                            // Depth-sorted brightness & size (dense & luminous when inhaled!)
                            let depthFade = max(0.12, min(1.0, (rz + 1.2) / 2.2))
                            let particleSize = (1.6 + depthFade * 3.0) * (0.85 + fill * 0.45)
                            let alpha = depthFade * (0.28 + fill * 0.58)

                            let color = i.isMultiple(of: 4) ? Color.white : phaseColor
                            let rect = CGRect(x: px - particleSize / 2, y: py - particleSize / 2, width: particleSize, height: particleSize)
                            context.fill(Path(ellipseIn: rect), with: .color(color.opacity(alpha)))
                        }

                        // Soft glowing inner heart core (pulses warm as lungs fill)
                        let coreR = 16.0 + fill * 34.0
                        context.fill(
                            Path(ellipseIn: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2)),
                            with: .radialGradient(
                                Gradient(colors: [
                                    Color.white.opacity(0.18 + fill * 0.28),
                                    phaseColor.opacity(0.12 + fill * 0.16),
                                    .clear
                                ]),
                                center: center,
                                startRadius: 2,
                                endRadius: coreR
                            )
                        )
                    }
                    .frame(width: dialSize + 44, height: dialSize + 44)
                }

                // Crisp phase label & countdown cleanly below the iris dial
                VStack(spacing: 5) {
                    Text(phaseLabel)
                        .font(BrinthTheme.serif(isRunning ? 32 : 26, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                        .contentTransition(.opacity)
                        .animation(.easeInOut(duration: 0.45), value: phaseLabel)

                    HStack(spacing: 8) {
                        if isRunning {
                            Circle()
                                .fill(phaseColor)
                                .frame(width: 6, height: 6)
                                .shadow(color: phaseColor.opacity(0.85), radius: 5)
                        }
                        Text(subtitle)
                            .font(BrinthTheme.sans(13, weight: .semibold))
                            .tracking(1.6)
                            .textCase(.uppercase)
                            .foregroundStyle(isRunning ? phaseColor : BrinthTheme.inkSecondary)
                    }
                }
            }
        }
    }

    private func computeFillAmount(t: TimeInterval) -> Double {
        guard isRunning else {
            return 0.45 + 0.28 * sin(t * 0.55)
        }
        return Double(max(0.0, min(1.0, (breathScale - 0.62) / 0.40)))
    }

    private func currentPhaseColor() -> Color {
        guard isRunning else { return world.accentColor }
        switch phase {
        case .inhale, .topUp:
            return world.accentColor
        case .hold, .rest:
            return Color(red: 0.99, green: 0.88, blue: 0.66) // warm golden suspension
        case .exhale:
            return Color(red: 0.72, green: 0.84, blue: 0.99) // soft airy release
        }
    }
}
