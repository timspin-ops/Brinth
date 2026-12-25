import SwiftUI

struct BirdPortalView: View {
    let breathScale: CGFloat          // ~0.62 (exhaled/low) ... ~1.06 (inhaled/high)
    let phase: BreathPhaseKind
    let phaseLabel: String
    let subtitle: String
    let isRunning: Bool
    let phaseProgress: Double
    let sessionProgress: Double
    let world: SanctuaryWorld

    private let portalSize: CGFloat = 276

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let altitude = Double(max(0.0, min(1.0, (breathScale - 0.62) / 0.42)))
            let journey = isRunning ? sessionProgress : (0.45 + 0.35 * sin(t * 0.08))

            // Gentle, occasional head-turn left & right ("looking around" slowly)
            let headYaw = computeHeadTurn(t: t)
            let bankAngle = sin(t * 0.28) * (isRunning ? 4.5 : 2.8)
            let pitchShift = computePitch(phase: phase, phaseProgress: phaseProgress, isRunning: isRunning)

            VStack(spacing: 22) {
                ZStack {
                    // Ambient outer glow behind the circular portal
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    world.accentColor.opacity(0.26 + 0.14 * altitude),
                                    world.secondaryGlow.opacity(0.12),
                                    .clear
                                ],
                                center: .center,
                                startRadius: portalSize * 0.30,
                                endRadius: portalSize * 0.72
                            )
                        )
                        .frame(width: portalSize * 1.45, height: portalSize * 1.45)
                        .blur(radius: 14)

                    // Circular atmospheric horizon portal (Nano Banana painting + live bird & mist)
                    ZStack {
                        // Painterly Nano Banana mountain sunrise cloud-sea gliding with breath altitude
                        Image("sky_portal_dawn")
                            .resizable()
                            .scaledToFill()
                            .frame(width: portalSize * 1.24, height: portalSize * 1.24)
                            .offset(
                                x: sin(t * 0.14) * 10.0,
                                y: CGFloat(14.0 - altitude * 28.0) + cos(t * 0.11) * 4.0
                            )
                            .brightness(isRunning ? (journey * 0.08 - 0.06) : 0.0)
                            .saturation(0.95 + journey * 0.18)

                        // Subtle evolving sunrise/dusk tint overlay matching active world
                        LinearGradient(
                            colors: [
                                world.scrimTop.opacity(0.45 - journey * 0.25),
                                Color.clear,
                                world.accentColor.opacity(0.10 + journey * 0.16)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )

                        // Live rear-view soaring bird + volumetric radial mist puffs
                        Canvas { context, size in
                            let w = size.width
                            let h = size.height

                            // 1. Back volumetric mist wisps
                            drawMistPuffs(context: context, size: size, t: t, altitude: altitude, foreground: false)

                            // 2. Rear-view detailed soaring bird flying away into the horizon
                            let birdY = isRunning
                                ? (h * 0.56 - altitude * h * 0.15) + sin(t * 1.0) * 2.5
                                : h * 0.52 + sin(t * 0.85) * 4.0
                            let birdCenter = CGPoint(x: w * 0.50 + sin(t * 0.34) * 4.5, y: birdY)
                            let birdScale = (isRunning ? (1.00 - altitude * 0.14) : 0.94)

                            drawRearViewBird(
                                context: context,
                                center: birdCenter,
                                scale: birdScale,
                                headYaw: headYaw,
                                phase: phase,
                                isRunning: isRunning,
                                t: t,
                                journey: journey,
                                bankRadians: bankAngle * .pi / 180.0
                            )

                            // 3. Foreground vapor wisps drifting past camera
                            drawMistPuffs(context: context, size: size, t: t, altitude: altitude, foreground: true)
                        }
                    }
                    .frame(width: portalSize, height: portalSize)
                    .clipShape(Circle())
                    .overlay {
                        // Delicate glass specular inner rim
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.55),
                                        world.accentColor.opacity(0.22),
                                        Color.white.opacity(0.10),
                                        Color.white.opacity(0.35)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.2
                            )
                    }
                    .shadow(color: Color.black.opacity(0.35), radius: 26, y: 12)
                    .rotation3DEffect(.degrees(pitchShift * 6.0), axis: (x: 1, y: 0, z: 0), perspective: 0.5)

                    // Outer faint guide track ring
                    Circle()
                        .strokeBorder(Color.white.opacity(0.14), lineWidth: 1.2)
                        .frame(width: portalSize + 20, height: portalSize + 20)

                    // Luminous progress arc going smoothly around the circle
                    Circle()
                        .trim(from: 0, to: isRunning ? CGFloat(phaseProgress) : 1.0)
                        .stroke(
                            world.accentColor.opacity(isRunning ? 0.92 : 0.28),
                            style: StrokeStyle(lineWidth: 2.6, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: portalSize + 20, height: portalSize + 20)
                }

                // Minimal phase readout cleanly BELOW the circle (never covers the bird!)
                VStack(spacing: 4) {
                    Text(phaseLabel)
                        .font(BrinthTheme.serif(isRunning ? 30 : 26, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                        .contentTransition(.opacity)
                        .animation(.easeInOut(duration: 0.45), value: phaseLabel)

                    Text(subtitle)
                        .font(BrinthTheme.sans(12, weight: .medium))
                        .tracking(1.6)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)
                }
            }
        }
    }

    // Slow natural head-turn left/right from time to time (with calm resting pauses)
    private func computeHeadTurn(t: TimeInterval) -> Double {
        let cycle = t.truncatingRemainder(dividingBy: 14.0)
        if cycle < 3.0 {
            return 0.0                                              // calm straight ahead
        } else if cycle < 5.5 {
            let u = (cycle - 3.0) / 2.5
            return -sin(u * .pi) * 1.0                              // slow glance left
        } else if cycle < 8.5 {
            return 0.0                                              // calm straight ahead
        } else if cycle < 11.2 {
            let u = (cycle - 8.5) / 2.7
            return sin(u * .pi) * 1.0                               // slow glance right
        } else {
            return 0.0
        }
    }

    private func computePitch(phase: BreathPhaseKind, phaseProgress: Double, isRunning: Bool) -> Double {
        guard isRunning else { return 0.0 }
        let bell = sin(phaseProgress * .pi)
        switch phase {
        case .inhale: return 0.75 * bell
        case .topUp: return 0.45
        case .hold, .rest: return 0.0
        case .exhale: return -0.65 * bell
        }
    }

    // MARK: - Color Helpers
    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * max(0.0, min(1.0, t))
    }

    private func mix(_ c1: (Double, Double, Double), _ c2: (Double, Double, Double), _ t: Double) -> Color {
        Color(red: lerp(c1.0, c2.0, t), green: lerp(c1.1, c2.1, t), blue: lerp(c1.2, c2.2, t))
    }

    private func drawPortalSky(context: GraphicsContext, size: CGSize, journey: Double) {
        let top: Color
        let mid: Color
        let horizon: Color

        switch world {
        case .tidepool:
            top = mix((0.06, 0.13, 0.22), (0.17, 0.34, 0.49), journey)
            mid = mix((0.16, 0.31, 0.42), (0.49, 0.65, 0.75), journey)
            horizon = mix((0.40, 0.54, 0.59), (0.98, 0.85, 0.72), journey)
        case .cedar:
            top = mix((0.06, 0.12, 0.12), (0.20, 0.25, 0.34), journey)
            mid = mix((0.17, 0.29, 0.25), (0.55, 0.43, 0.38), journey)
            horizon = mix((0.42, 0.48, 0.39), (0.95, 0.70, 0.50), journey)
        case .saltflat:
            top = mix((0.04, 0.06, 0.15), (0.17, 0.21, 0.42), journey)
            mid = mix((0.13, 0.17, 0.34), (0.45, 0.43, 0.64), journey)
            horizon = mix((0.35, 0.40, 0.58), (0.92, 0.76, 0.80), journey)
        case .alcove:
            top = mix((0.19, 0.12, 0.14), (0.34, 0.27, 0.38), journey)
            mid = mix((0.44, 0.27, 0.23), (0.78, 0.52, 0.38), journey)
            horizon = mix((0.76, 0.51, 0.38), (0.99, 0.86, 0.66), journey)
        }

        let grad = Gradient(stops: [
            .init(color: top, location: 0.0),
            .init(color: mid, location: 0.48),
            .init(color: horizon, location: 0.72),
            .init(color: mid.opacity(0.88), location: 1.0)
        ])
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(grad, startPoint: CGPoint(x: size.width * 0.5, y: 0), endPoint: CGPoint(x: size.width * 0.5, y: size.height))
        )
    }

    private func drawPortalSun(context: GraphicsContext, size: CGSize, journey: Double, altitude: Double, t: TimeInterval) {
        let cx = size.width * 0.50
        let cy = size.height * (0.64 - journey * 0.20) + altitude * 14.0
        let r = size.width * 0.105
        let haloR = r * (3.2 + 0.12 * sin(t * 0.7))

        context.fill(
            Path(ellipseIn: CGRect(x: cx - haloR, y: cy - haloR, width: haloR * 2, height: haloR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    Color(red: 1.0, green: 0.95, blue: 0.84).opacity(0.62 + journey * 0.18),
                    Color(red: 0.98, green: 0.80, blue: 0.64).opacity(0.24),
                    .clear
                ]),
                center: CGPoint(x: cx, y: cy),
                startRadius: r * 0.25,
                endRadius: haloR
            )
        )

        context.fill(
            Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    Color.white.opacity(0.98),
                    Color(red: 1.0, green: 0.94, blue: 0.82).opacity(0.88),
                    .clear
                ]),
                center: CGPoint(x: cx, y: cy),
                startRadius: 0,
                endRadius: r * 1.15
            )
        )
    }

    private func drawPortalMountains(context: GraphicsContext, size: CGSize, altitude: Double, t: TimeInterval, journey: Double) {
        let w = size.width
        let h = size.height

        let ridges: [(yFrac: Double, amp: Double, freq: Double, phase: Double, color: Color)] = [
            (0.66 + altitude * 0.04, 18, 0.024, 0.6 + t * 0.04, Color(red: 0.22, green: 0.30, blue: 0.40).opacity(0.50 - journey * 0.10)),
            (0.73 + altitude * 0.06, 22, 0.031, 2.2 - t * 0.03, Color(red: 0.12, green: 0.19, blue: 0.28).opacity(0.76)),
            (0.81 + altitude * 0.09, 20, 0.038, 4.1 + t * 0.02, Color(red: 0.05, green: 0.09, blue: 0.15).opacity(0.92))
        ]

        for ridge in ridges {
            var p = Path()
            let baseY = h * ridge.yFrac
            p.move(to: CGPoint(x: 0, y: h))
            var x = 0.0
            while x <= w + 4 {
                // Gently dip toward center valley so the bird flies straight through the mountain pass!
                let normX = (x / w) * 2.0 - 1.0
                let valley = abs(normX) * abs(normX) * -14.0
                let peaks = sin(x * ridge.freq + ridge.phase) * ridge.amp * 0.58
                    + cos(x * ridge.freq * 2.1 + ridge.phase * 1.4) * ridge.amp * 0.30
                p.addLine(to: CGPoint(x: x, y: baseY + valley + peaks))
                x += 4
            }
            p.addLine(to: CGPoint(x: w, y: h))
            p.closeSubpath()
            context.fill(p, with: .color(ridge.color))
        }
    }

    private func drawMistPuffs(context: GraphicsContext, size: CGSize, t: TimeInterval, altitude: Double, foreground: Bool) {
        let w = size.width
        let h = size.height
        let count = foreground ? 12 : 18

        for i in 0..<count {
            let seed = Double(i) * 2.71 + (foreground ? 7.3 : 0.0)
            let speed = foreground ? 0.16 : 0.09
            // Smooth radial expansion as clouds drift toward/past the rear camera
            let z = (t * speed + seed * 0.17).truncatingRemainder(dividingBy: 1.0)
            let angle = seed * 1.9
            let spread = 12.0 + z * (w * 0.62)
            let x = w * 0.5 + cos(angle) * spread * 1.15
            let y = h * (foreground ? 0.62 : 0.58) + sin(angle) * spread * 0.48 + altitude * (foreground ? 24.0 : 12.0)

            let rx = (18.0 + z * 54.0) * (foreground ? 1.25 : 1.05)
            let ry = rx * 0.46
            let fade = sin(z * .pi)
            let alpha = fade * (foreground ? 0.13 : 0.18)

            context.fill(
                Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)),
                with: .radialGradient(
                    Gradient(colors: [Color.white.opacity(alpha), Color.white.opacity(alpha * 0.35), .clear]),
                    center: CGPoint(x: x, y: y),
                    startRadius: 1,
                    endRadius: rx
                )
            )
        }
    }

    // MARK: - Detailed Rear-View Soaring Bird (flying away into the horizon)
    private func drawRearViewBird(
        context: GraphicsContext,
        center: CGPoint,
        scale: Double,
        headYaw: Double,
        phase: BreathPhaseKind,
        isRunning: Bool,
        t: TimeInterval,
        journey: Double,
        bankRadians: Double
    ) {
        var ctx = context
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: .radians(bankRadians))
        ctx.scaleBy(x: scale, y: scale)

        // Organic wing articulation tuned to breath phase
        let flapSpeed: Double
        let flapAmp: Double
        let dihedral: Double
        let tailSpread: Double

        if !isRunning {
            flapSpeed = 1.35
            flapAmp = 10.0
            dihedral = -12.0
            tailSpread = 1.0
        } else {
            switch phase {
            case .inhale:
                flapSpeed = 2.15
                flapAmp = 22.0
                dihedral = -14.0
                tailSpread = 0.88
            case .topUp:
                flapSpeed = 2.5
                flapAmp = 14.0
                dihedral = -18.0
                tailSpread = 0.85
            case .hold, .rest:
                flapSpeed = 0.72
                flapAmp = 4.5
                dihedral = -16.0
                tailSpread = 1.02
            case .exhale:
                flapSpeed = 0.95
                flapAmp = 8.0
                dihedral = -6.0
                tailSpread = 1.15
            }
        }

        let innerLift = sin(t * flapSpeed) * flapAmp + dihedral
        let outerLift = sin(t * flapSpeed - 0.55) * (flapAmp * 0.72) + dihedral * 1.15

        // Soft ivory-slate dorsal feather palette (catches the sunrise glow!)
        let plumageDark = mix((0.12, 0.16, 0.23), (0.20, 0.22, 0.28), journey)
        let plumageMid = mix((0.28, 0.34, 0.42), (0.44, 0.42, 0.46), journey)
        let plumageLight = mix((0.68, 0.74, 0.80), (0.94, 0.88, 0.82), journey)
        let rimGold = Color(red: 1.0, green: 0.94, blue: 0.82).opacity(0.68 + journey * 0.26)

        // Draw symmetric left (-1) and right (+1) articulated wings with individual layered primary feathers
        for side in [-1.0, 1.0] {
            // Primary flight feathers (tapered outer wing tips)
            let featherCount = 8
            for f in 0..<featherCount {
                let frac = Double(f) / Double(featherCount - 1)
                let baseX = side * (30.0 + frac * 54.0)
                let baseY = innerLift * (0.4 + frac * 0.45) + (1.0 - frac) * 4.0
                let tipX = side * (56.0 + frac * 54.0)
                let tipY = (outerLift - 12.0 + frac * 18.0) - (1.0 - frac) * 6.0

                var feather = Path()
                feather.move(to: CGPoint(x: baseX, y: baseY - 3.0))
                feather.addQuadCurve(
                    to: CGPoint(x: tipX, y: tipY),
                    control: CGPoint(x: (baseX + tipX) * 0.5, y: (baseY + tipY) * 0.5 - 6.0)
                )
                feather.addQuadCurve(
                    to: CGPoint(x: baseX, y: baseY + 6.5),
                    control: CGPoint(x: (baseX + tipX) * 0.5 - side * 4.0, y: (baseY + tipY) * 0.5 + 5.0)
                )
                feather.closeSubpath()

                let fColor = f >= 5 ? plumageDark : plumageMid
                ctx.fill(feather, with: .color(fColor.opacity(0.94)))
                ctx.stroke(feather, with: .color(rimGold.opacity(0.20 + frac * 0.16)), lineWidth: 0.45)
            }

            // Main sculpted wing foil (coverts & smooth arched silhouette)
            var wing = Path()
            wing.move(to: CGPoint(x: side * 7.0, y: -4.0))
            wing.addCurve(
                to: CGPoint(x: side * 52.0, y: innerLift - 8.0),
                control1: CGPoint(x: side * 20.0, y: -12.0 + innerLift * 0.42),
                control2: CGPoint(x: side * 38.0, y: innerLift - 12.0)
            )
            wing.addCurve(
                to: CGPoint(x: side * 98.0, y: outerLift - 4.0),
                control1: CGPoint(x: side * 68.0, y: innerLift - 10.0),
                control2: CGPoint(x: side * 86.0, y: outerLift - 10.0)
            )
            wing.addCurve(
                to: CGPoint(x: side * 56.0, y: innerLift + 16.0),
                control1: CGPoint(x: side * 88.0, y: outerLift + 8.0),
                control2: CGPoint(x: side * 70.0, y: innerLift + 14.0)
            )
            wing.addCurve(
                to: CGPoint(x: side * 11.0, y: 12.0),
                control1: CGPoint(x: side * 36.0, y: innerLift + 18.0),
                control2: CGPoint(x: side * 22.0, y: 16.0)
            )
            wing.closeSubpath()

            ctx.fill(
                wing,
                with: .linearGradient(
                    Gradient(colors: [plumageLight, plumageMid, plumageDark]),
                    startPoint: CGPoint(x: side * 20, y: innerLift - 14),
                    endPoint: CGPoint(x: side * 60, y: innerLift + 18)
                )
            )

            // Crisp sunlit leading edge rim
            var leadingEdge = Path()
            leadingEdge.move(to: CGPoint(x: side * 7.0, y: -4.0))
            leadingEdge.addCurve(
                to: CGPoint(x: side * 52.0, y: innerLift - 8.0),
                control1: CGPoint(x: side * 20.0, y: -12.0 + innerLift * 0.42),
                control2: CGPoint(x: side * 38.0, y: innerLift - 12.0)
            )
            leadingEdge.addCurve(
                to: CGPoint(x: side * 98.0, y: outerLift - 4.0),
                control1: CGPoint(x: side * 68.0, y: innerLift - 10.0),
                control2: CGPoint(x: side * 86.0, y: outerLift - 10.0)
            )
            ctx.stroke(leadingEdge, with: .color(rimGold), lineWidth: 1.15)
        }

        // Fanned layered tail feathers (rectrices)
        let tailCount = 7
        for i in 0..<tailCount {
            let norm = (Double(i) / Double(tailCount - 1)) * 2.0 - 1.0
            let spreadX = norm * 16.0 * tailSpread
            let tailLen = 30.0 - abs(norm) * 5.0
            var tf = Path()
            tf.move(to: CGPoint(x: norm * 3.5, y: 10.0))
            tf.addQuadCurve(
                to: CGPoint(x: spreadX, y: 10.0 + tailLen),
                control: CGPoint(x: spreadX * 0.72, y: 10.0 + tailLen * 0.52)
            )
            tf.addQuadCurve(
                to: CGPoint(x: norm * 1.5, y: 10.0),
                control: CGPoint(x: spreadX * 0.35, y: 10.0 + tailLen * 0.65)
            )
            tf.closeSubpath()
            ctx.fill(tf, with: .color(i.isMultiple(of: 2) ? plumageDark : plumageMid))
        }

        // Sculpted torso / dorsal mantle (viewed from directly behind)
        let bodyRect = CGRect(x: -11.5, y: -12.0, width: 23.0, height: 32.0)
        ctx.fill(
            Path(ellipseIn: bodyRect),
            with: .radialGradient(
                Gradient(colors: [plumageLight.opacity(0.96), plumageMid, plumageDark]),
                center: CGPoint(x: 0, y: -4.0),
                startRadius: 2,
                endRadius: 20
            )
        )

        // Subtle head & neck peeking forward (turns slowly left & right!)
        let headX = headYaw * 4.2
        let headY = -15.5 + abs(headYaw) * 0.8
        let headRect = CGRect(x: headX - 6.8, y: headY - 6.5, width: 13.6, height: 13.0)

        // Tiny beak tip visible when head turns left or right!
        if abs(headYaw) > 0.22 {
            let dir = headYaw > 0 ? 1.0 : -1.0
            var beak = Path()
            beak.move(to: CGPoint(x: headX + dir * 5.2, y: headY - 1.5))
            beak.addLine(to: CGPoint(x: headX + dir * (6.8 + abs(headYaw) * 5.0), y: headY + 0.5))
            beak.addLine(to: CGPoint(x: headX + dir * 5.2, y: headY + 2.5))
            beak.closeSubpath()
            ctx.fill(beak, with: .color(Color(red: 0.94, green: 0.80, blue: 0.54).opacity(0.95)))
        }

        ctx.fill(
            Path(ellipseIn: headRect),
            with: .radialGradient(
                Gradient(colors: [plumageLight, plumageMid, plumageDark]),
                center: CGPoint(x: headX, y: headY - 2.0),
                startRadius: 1,
                endRadius: 9
            )
        )
        ctx.stroke(Path(ellipseIn: headRect), with: .color(rimGold.opacity(0.60)), lineWidth: 0.7)
    }
}
