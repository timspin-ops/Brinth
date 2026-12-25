import SwiftUI

struct TouchRipple: Identifiable {
    let id = UUID()
    let origin: CGPoint
    let bornAt: TimeInterval
}

struct LivingBreathOrb: View {
    let scale: CGFloat
    let phaseLabel: String
    let subtitle: String
    let isRunning: Bool
    let phaseProgress: Double
    let cycleCount: Int
    let world: SanctuaryWorld

    @State private var ripples: [TouchRipple] = []

    private var evolutionStage: Int {
        guard isRunning else { return 0 }
        return min(5, cycleCount / 1)
    }

    private var evolutionLabel: String {
        switch evolutionStage {
        case 0: return "Still Surface"
        case 1: return "First Harmonic"
        case 2: return "Dual Resonance"
        case 3: return "Lotus Drift"
        case 4: return "Aurora Braid"
        default: return "Deep Convergence"
        }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let breathAmount = Double(max(0, min(1.2, (scale - 0.58) / 0.48)))
            let morph = Double(evolutionStage) + (isRunning ? phaseProgress * 0.35 : 0.0)

            ZStack {
                // Deep atmospheric glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                world.accentColor.opacity(0.24 + 0.14 * breathAmount),
                                world.secondaryGlow.opacity(0.14 + 0.08 * breathAmount),
                                .clear
                            ],
                            center: .center,
                            startRadius: 16,
                            endRadius: 185
                        )
                    )
                    .frame(width: 360, height: 360)
                    .scaleEffect(0.88 + 0.22 * scale)
                    .blur(radius: 20)

                // Evolving generative Canvas visualizer
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let baseRadius = min(size.width, size.height) * 0.29 * Double(0.76 + 0.32 * scale)

                    // Draw interactive touch ripples
                    for ripple in ripples {
                        let age = t - ripple.bornAt
                        guard age >= 0 && age < 2.2 else { continue }
                        let p = age / 2.2
                        let r = 18.0 + p * 160.0
                        let alpha = (1.0 - p) * (1.0 - p) * 0.42
                        let rect = CGRect(x: ripple.origin.x - r, y: ripple.origin.y - r, width: r * 2, height: r * 2)
                        context.stroke(
                            Path(ellipseIn: rect),
                            with: .color(world.accentColor.opacity(alpha)),
                            lineWidth: 1.6 * (1.0 - p * 0.6)
                        )
                    }

                    switch world {
                    case .tidepool:
                        drawTidalInterference(context: context, center: center, radius: baseRadius, t: t, breath: breathAmount, morph: morph)
                    case .cedar:
                        drawPhyllotaxisBloom(context: context, center: center, radius: baseRadius, t: t, breath: breathAmount, morph: morph)
                    case .saltflat:
                        drawCelestialLissajous(context: context, center: center, radius: baseRadius, t: t, breath: breathAmount, morph: morph)
                    case .alcove:
                        drawAmberRoseGeometry(context: context, center: center, radius: baseRadius, t: t, breath: breathAmount, morph: morph)
                    }

                    // Active breath phase progress ring
                    if isRunning {
                        let arcRadius = baseRadius * 1.18
                        var arcPath = Path()
                        arcPath.addArc(
                            center: center,
                            radius: arcRadius,
                            startAngle: .degrees(-90),
                            endAngle: .degrees(-90 + 360.0 * phaseProgress),
                            clockwise: false
                        )
                        context.stroke(
                            arcPath,
                            with: .color(world.accentColor.opacity(0.68)),
                            style: StrokeStyle(lineWidth: 1.8, lineCap: .round)
                        )
                    }
                }
                .frame(width: 360, height: 340)
                .contentShape(Rectangle())
                .gesture(
                    SpatialTapGesture()
                        .onEnded { value in
                            let now = Date().timeIntervalSinceReferenceDate
                            ripples.removeAll { now - $0.bornAt > 2.2 }
                            ripples.append(TouchRipple(origin: value.location, bornAt: now))
                        }
                )

                // Soft frosted core lens so typography stays effortlessly legible
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.black.opacity(0.32),
                                Color.black.opacity(0.14),
                                .clear
                            ],
                            center: .center,
                            startRadius: 12,
                            endRadius: 82
                        )
                    )
                    .frame(width: 164, height: 164)
                    .allowsHitTesting(false)

                // Center typography
                VStack(spacing: 5) {
                    Text(phaseLabel)
                        .font(BrinthTheme.serif(isRunning ? 29 : 25, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                        .contentTransition(.opacity)
                        .animation(.easeInOut(duration: 0.45), value: phaseLabel)

                    Text(subtitle)
                        .font(BrinthTheme.sans(12, weight: .medium))
                        .tracking(1.4)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)

                    if isRunning {
                        Text(evolutionLabel)
                            .font(BrinthTheme.sans(10, weight: .medium))
                            .tracking(1.1)
                            .textCase(.uppercase)
                            .foregroundStyle(world.accentColor.opacity(0.82))
                            .padding(.top, 2)
                            .transition(.opacity)
                    }
                }
                .allowsHitTesting(false)
            }
        }
        .frame(height: 340)
    }

    // 1. Tidepool Dawn: overlapping caustic sine-wave interference rings
    private func drawTidalInterference(context: GraphicsContext, center: CGPoint, radius: Double, t: TimeInterval, breath: Double, morph: Double) {
        let ringCount = 5 + min(4, Int(morph))
        let lobes = 3.0 + floor(min(5.0, morph * 0.85))
        let steps = 120

        for rIdx in 0..<ringCount {
            let layer = Double(rIdx) / Double(max(1, ringCount - 1))
            let rBase = radius * (0.62 + layer * 0.56)
            var path = Path()

            for s in 0...steps {
                let theta = (Double(s) / Double(steps)) * 2.0 * .pi
                let wave1 = sin(theta * lobes + t * (0.55 + layer * 0.25) + Double(rIdx) * 0.9)
                let wave2 = cos(theta * (lobes + 2.0) - t * 0.35 + Double(rIdx) * 1.4)
                let amp = (5.0 + 13.0 * breath) * (0.45 + 0.55 * layer)
                let r = rBase + (wave1 * 0.65 + wave2 * 0.35) * amp
                let pt = CGPoint(x: center.x + cos(theta) * r, y: center.y + sin(theta) * r)
                if s == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()

            let alpha = 0.14 + (1.0 - abs(layer - 0.5) * 1.5) * 0.38
            let color = rIdx.isMultiple(of: 2) ? world.accentColor : Color.white
            context.stroke(path, with: .color(color.opacity(max(0.08, alpha))), lineWidth: rIdx == ringCount / 2 ? 1.5 : 0.95)
        }
    }

    // 2. Cedar Dusk: breathing golden-angle Fibonacci phyllotaxis spiral
    private func drawPhyllotaxisBloom(context: GraphicsContext, center: CGPoint, radius: Double, t: TimeInterval, breath: Double, morph: Double) {
        let count = 72 + min(48, Int(morph * 12))
        let goldenAngle = 2.399963229728653 // ~137.508°
        let twist = t * 0.12 + morph * 0.18

        for i in 0..<count {
            let frac = Double(i) / Double(count)
            let angle = Double(i) * goldenAngle + twist + sin(t * 0.4 + frac * 3.0) * (0.08 + 0.12 * breath)
            let r = radius * 1.18 * sqrt(frac) * (0.76 + 0.28 * breath)
            let x = center.x + cos(angle) * r
            let y = center.y + sin(angle) * r

            let pulse = 0.5 + 0.5 * sin(t * 1.1 - frac * 6.0)
            let dotSize = 1.6 + frac * 3.2 + pulse * 1.4
            let alpha = (0.14 + 0.46 * (1.0 - frac * 0.65)) * (0.65 + 0.35 * pulse)
            let rect = CGRect(x: x - dotSize / 2, y: y - dotSize / 2, width: dotSize, height: dotSize)
            let color = i.isMultiple(of: 3) ? Color.white : world.accentColor
            context.fill(Path(ellipseIn: rect), with: .color(color.opacity(alpha)))
        }

        // Delicate outer halo ring
        let outerR = radius * 1.16
        context.stroke(
            Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)),
            with: .color(world.accentColor.opacity(0.24 + 0.16 * breath)),
            lineWidth: 0.9
        )
    }

    // 3. Salt Flat Moon: hypnotic Lissajous starlight ribbons
    private func drawCelestialLissajous(context: GraphicsContext, center: CGPoint, radius: Double, t: TimeInterval, breath: Double, morph: Double) {
        let ribbonCount = 3 + min(3, Int(morph * 0.6))
        let freqA = 2.0 + floor(min(3.0, morph * 0.45))
        let freqB = 3.0 + floor(min(4.0, morph * 0.55))
        let steps = 180

        for idx in 0..<ribbonCount {
            let phaseShift = Double(idx) * 0.42 + t * 0.22
            var path = Path()
            let scaleMod = 0.88 + Double(idx) * 0.08 + 0.10 * breath
            for s in 0...steps {
                let u = (Double(s) / Double(steps)) * 2.0 * .pi
                let x = center.x + sin(freqA * u + phaseShift) * radius * scaleMod
                let y = center.y + sin(freqB * u + t * 0.14) * radius * scaleMod * 0.92
                let pt = CGPoint(x: x, y: y)
                if s == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()

            let alpha = 0.16 + (Double(ribbonCount - idx) / Double(ribbonCount)) * 0.34
            let color = idx == 0 ? Color.white : world.accentColor
            context.stroke(path, with: .color(color.opacity(alpha)), lineWidth: idx == 0 ? 1.3 : 0.85)
        }

        // Orbiting silver dust
        for i in 0..<18 {
            let seed = Double(i) * 1.618
            let a = t * (0.09 + Double(i % 4) * 0.02) + seed
            let r = radius * (0.95 + 0.35 * (0.5 + 0.5 * sin(seed * 3)))
            let pt = CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r)
            let d = 1.6 + Double(i % 3) * 0.8
            context.fill(
                Path(ellipseIn: CGRect(x: pt.x - d / 2, y: pt.y - d / 2, width: d, height: d)),
                with: .color(Color.white.opacity(0.28 + 0.30 * (0.5 + 0.5 * sin(t + seed))))
            )
        }
    }

    // 4. Sunlit Alcove: evolving warm polar rose harmonic petals
    private func drawAmberRoseGeometry(context: GraphicsContext, center: CGPoint, radius: Double, t: TimeInterval, breath: Double, morph: Double) {
        let petals = 4.0 + floor(min(6.0, morph))
        let layers = 4 + min(3, Int(morph * 0.6))
        let steps = 160

        for l in 0..<layers {
            let frac = Double(l) / Double(max(1, layers - 1))
            let rot = t * (0.14 - frac * 0.06) + Double(l) * 0.48
            var path = Path()
            let rOuter = radius * (0.64 + frac * 0.56)

            for s in 0...steps {
                let theta = (Double(s) / Double(steps)) * 2.0 * .pi
                let petalMod = 0.72 + (0.28 + 0.16 * breath) * cos(petals * theta + rot)
                let r = rOuter * petalMod
                let pt = CGPoint(x: center.x + cos(theta) * r, y: center.y + sin(theta) * r)
                if s == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()

            let alpha = 0.14 + (1.0 - frac * 0.55) * 0.36
            let color = l.isMultiple(of: 2) ? world.accentColor : Color.white
            context.stroke(path, with: .color(color.opacity(alpha)), lineWidth: l == 0 ? 1.4 : 0.9)
        }
    }
}
