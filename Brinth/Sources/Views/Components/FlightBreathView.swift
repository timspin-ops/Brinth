import SwiftUI

struct FlightBreathView: View {
    let breathScale: CGFloat          // ~0.62 (exhaled/low) ... ~1.06 (inhaled/high)
    let phase: BreathPhaseKind
    let phaseLabel: String
    let subtitle: String
    let isRunning: Bool
    let phaseProgress: Double
    let sessionProgress: Double       // 0.0 (start) -> 1.0 (dawn/dusk complete)
    let world: SanctuaryWorld

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let altitude = Double(max(0.0, min(1.0, (breathScale - 0.62) / 0.42)))
            let journey = isRunning ? sessionProgress : (0.5 + 0.35 * sin(t * 0.06))
            let birdPitch = computeTargetPitch(phase: phase, phaseProgress: phaseProgress, isRunning: isRunning, t: t)

            ZStack {
                // Full-bleed living sky + sun/moon + parallax mountains + volumetric mist + articulated bird
                Canvas { context, size in
                    let w = size.width
                    let h = size.height

                    // 1. Evolving Sunrise / Sunset Sky
                    drawSky(context: context, size: size, journey: journey)

                    // 2. Luminous Sun / Moon with soft corona
                    drawCelestialBody(context: context, size: size, journey: journey, altitude: altitude, t: t)

                    // 3. Distant haze strata behind mountains
                    drawHazeGlow(context: context, size: size, journey: journey, altitude: altitude)

                    // 4. Three layered parallax mountain ridges shifting with bird altitude
                    drawMountains(context: context, size: size, t: t, altitude: altitude, journey: journey)

                    // 5. Back volumetric mist / point-cloud layer
                    drawMistClouds(context: context, size: size, t: t, altitude: altitude, foreground: false)

                    // 6. Graceful articulated bird (soars higher on inhale, dips on exhale, glides level on hold)
                    let birdX = w * 0.48 + sin(t * 0.32) * 10.0
                    let idleBob = sin(t * 0.85) * 9.0
                    let baseBirdY = h * 0.43
                    let birdY = isRunning
                        ? (h * 0.56 - altitude * h * 0.25) + sin(t * 1.1) * 4.0
                        : baseBirdY + idleBob

                    drawBird(
                        context: context,
                        center: CGPoint(x: birdX, y: birdY),
                        scale: min(w, h) / 400.0 * 1.08,
                        pitch: birdPitch,
                        phase: phase,
                        isRunning: isRunning,
                        t: t,
                        journey: journey
                    )

                    // 7. Foreground translucent mist / point-cloud wisps you literally fly through
                    drawMistClouds(context: context, size: size, t: t, altitude: altitude, foreground: true)
                }
                .ignoresSafeArea()

                // Quiet floating phase cue in the serene upper sky (never blocks the bird!)
                VStack(spacing: 6) {
                    Spacer()
                        .frame(height: 88)

                    Text(phaseLabel)
                        .font(BrinthTheme.serif(isRunning ? 34 : 28, weight: .regular))
                        .foregroundStyle(Color.white.opacity(0.96))
                        .shadow(color: .black.opacity(0.28), radius: 14, y: 3)
                        .contentTransition(.opacity)
                        .animation(.easeInOut(duration: 0.55), value: phaseLabel)

                    HStack(spacing: 10) {
                        Text(subtitle)
                            .font(BrinthTheme.sans(12, weight: .medium))
                            .tracking(1.6)
                            .textCase(.uppercase)
                            .foregroundStyle(Color.white.opacity(0.78))

                        if isRunning {
                            Capsule()
                                .fill(Color.white.opacity(0.22))
                                .frame(width: 54, height: 3)
                                .overlay(alignment: .leading) {
                                    Capsule()
                                        .fill(world.accentColor.opacity(0.92))
                                        .frame(width: max(3, 54 * phaseProgress), height: 3)
                                }
                        }
                    }

                    Spacer()
                }
                .allowsHitTesting(false)
            }
        }
    }

    // MARK: - Pitch Choreography
    private func computeTargetPitch(phase: BreathPhaseKind, phaseProgress: Double, isRunning: Bool, t: TimeInterval) -> Double {
        guard isRunning else {
            return sin(t * 0.55) * 0.06
        }
        // Smooth bell curve eases into and out of each tilt
        let bell = sin(phaseProgress * .pi)
        switch phase {
        case .inhale:
            return -(0.12 + 0.16 * bell)       // negative = nose angled gracefully UP
        case .topUp:
            return -0.22 * (1.0 - phaseProgress * 0.4)
        case .hold, .rest:
            return sin(t * 0.9) * 0.025        // serene level soaring
        case .exhale:
            return 0.10 + 0.15 * bell          // positive = nose angled gently DOWN
        }
    }

    // MARK: - Color Palette Evolution (Dawn -> Sunrise -> Golden -> Dusk)
    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * max(0.0, min(1.0, t))
    }

    private func mixColor(_ c1: (Double, Double, Double), _ c2: (Double, Double, Double), _ t: Double) -> Color {
        Color(red: lerp(c1.0, c2.0, t), green: lerp(c1.1, c2.1, t), blue: lerp(c1.2, c2.2, t))
    }

    private func skyColors(journey: Double) -> (top: Color, mid: Color, horizon: Color) {
        switch world {
        case .tidepool:
            // Deep coastal indigo-teal -> misty sea-glass dawn -> luminous pearl sunrise
            let top = mixColor((0.05, 0.11, 0.19), (0.14, 0.30, 0.44), journey)
            let mid = mixColor((0.11, 0.24, 0.33), (0.42, 0.58, 0.68), journey)
            let hor = mixColor((0.28, 0.43, 0.48), (0.95, 0.80, 0.68), journey)
            return (top, mid, hor)
        case .cedar:
            // Pine twilight -> misty golden dusk -> glowing ember sunset
            let top = mixColor((0.05, 0.10, 0.10), (0.18, 0.22, 0.30), journey)
            let mid = mixColor((0.13, 0.24, 0.21), (0.48, 0.38, 0.34), journey)
            let hor = mixColor((0.35, 0.42, 0.33), (0.92, 0.64, 0.44), journey)
            return (top, mid, hor)
        case .saltflat:
            // Midnight obsidian -> silver moonrise -> pale rose-lavender dawn
            let top = mixColor((0.03, 0.04, 0.11), (0.14, 0.17, 0.36), journey)
            let mid = mixColor((0.09, 0.12, 0.26), (0.38, 0.36, 0.56), journey)
            let hor = mixColor((0.26, 0.30, 0.48), (0.88, 0.72, 0.76), journey)
            return (top, mid, hor)
        case .alcove:
            // Warm umber dusk -> sunlit terracotta -> champagne gold morning
            let top = mixColor((0.16, 0.11, 0.13), (0.30, 0.24, 0.34), journey)
            let mid = mixColor((0.36, 0.22, 0.19), (0.72, 0.46, 0.34), journey)
            let hor = mixColor((0.68, 0.44, 0.32), (0.98, 0.83, 0.60), journey)
            return (top, mid, hor)
        }
    }

    // MARK: - Drawing Layers
    private func drawSky(context: GraphicsContext, size: CGSize, journey: Double) {
        let palette = skyColors(journey: journey)
        let grad = Gradient(stops: [
            .init(color: palette.top, location: 0.0),
            .init(color: palette.mid, location: 0.48),
            .init(color: palette.horizon, location: 0.78),
            .init(color: palette.mid.opacity(0.85), location: 1.0)
        ])
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(grad, startPoint: CGPoint(x: size.width * 0.5, y: 0), endPoint: CGPoint(x: size.width * 0.5, y: size.height))
        )
    }

    private func drawCelestialBody(context: GraphicsContext, size: CGSize, journey: Double, altitude: Double, t: TimeInterval) {
        let x = size.width * (0.28 + journey * 0.44)
        let baseY = size.height * (0.64 - journey * 0.30) + altitude * 18.0
        let sunR = min(size.width, size.height) * 0.095
        let breatheGlow = 1.0 + 0.06 * sin(t * 0.6)

        // Wide atmospheric corona
        let outerR = sunR * 3.8 * breatheGlow
        context.fill(
            Path(ellipseIn: CGRect(x: x - outerR, y: baseY - outerR, width: outerR * 2, height: outerR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    Color(red: 1.0, green: 0.94, blue: 0.82).opacity(0.45 + journey * 0.20),
                    Color(red: 0.98, green: 0.78, blue: 0.62).opacity(0.18 + journey * 0.10),
                    .clear
                ]),
                center: CGPoint(x: x, y: baseY),
                startRadius: sunR * 0.3,
                endRadius: outerR
            )
        )

        // Crisp luminous sun/moon disc
        context.fill(
            Path(ellipseIn: CGRect(x: x - sunR, y: baseY - sunR, width: sunR * 2, height: sunR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    Color.white.opacity(0.96),
                    Color(red: 1.0, green: 0.93, blue: 0.80).opacity(0.88),
                    Color(red: 1.0, green: 0.86, blue: 0.70).opacity(0.0)
                ]),
                center: CGPoint(x: x, y: baseY),
                startRadius: 0,
                endRadius: sunR * 1.15
            )
        )
    }

    private func drawHazeGlow(context: GraphicsContext, size: CGSize, journey: Double, altitude: Double) {
        let hazeY = size.height * (0.64 + altitude * 0.04)
        let grad = Gradient(colors: [
            .clear,
            Color.white.opacity(0.14 + journey * 0.10),
            .clear
        ])
        context.fill(
            Path(CGRect(x: 0, y: hazeY - 90, width: size.width, height: 180)),
            with: .linearGradient(grad, startPoint: CGPoint(x: 0, y: hazeY - 90), endPoint: CGPoint(x: 0, y: hazeY + 90))
        )
    }

    private func drawMountains(context: GraphicsContext, size: CGSize, t: TimeInterval, altitude: Double, journey: Double) {
        let w = size.width
        let h = size.height

        // Distant, mid, near ridges — shift vertically down as bird climbs up (parallax!)
        let layers: [(baseY: Double, amp: Double, speed: Double, freq: Double, phase: Double, color: Color)] = [
            (0.61 + altitude * 0.035, 34, 6.0, 0.0085, 0.4, Color(red: 0.18, green: 0.27, blue: 0.36).opacity(0.48 - journey * 0.10)),
            (0.68 + altitude * 0.055, 42, 13.0, 0.0105, 2.1, Color(red: 0.10, green: 0.17, blue: 0.25).opacity(0.72)),
            (0.76 + altitude * 0.080, 38, 24.0, 0.0125, 4.0, Color(red: 0.04, green: 0.08, blue: 0.13).opacity(0.92))
        ]

        for layer in layers {
            var path = Path()
            let scroll = t * layer.speed
            let step = 8.0
            let y0 = h * layer.baseY
            path.move(to: CGPoint(x: 0, y: h))

            var x = 0.0
            while x <= w + step {
                let wx = x + scroll
                let ridge =
                    sin(wx * layer.freq + layer.phase) * layer.amp * 0.62 +
                    sin(wx * layer.freq * 2.15 + layer.phase * 1.7) * layer.amp * 0.28 +
                    cos(wx * layer.freq * 0.48 + layer.phase * 0.8) * layer.amp * 0.38
                path.addLine(to: CGPoint(x: x, y: y0 + ridge))
                x += step
            }
            path.addLine(to: CGPoint(x: w, y: h))
            path.closeSubpath()

            context.fill(path, with: .color(layer.color))
        }
    }

    // Soft volumetric point-cloud mist puffs (no harsh cut-out clouds!)
    private func drawMistClouds(context: GraphicsContext, size: CGSize, t: TimeInterval, altitude: Double, foreground: Bool) {
        let w = size.width
        let h = size.height
        let puffCount = foreground ? 26 : 38
        let speedBase = foreground ? 34.0 : 14.0
        let parallaxY = foreground ? altitude * 95.0 : altitude * 32.0

        for i in 0..<puffCount {
            let seed = Double(i) * 3.173 + (foreground ? 11.4 : 0.0)
            let span = w + 260.0
            let speed = speedBase + Double(i % 5) * (foreground ? 6.5 : 2.8)
            let rawX = (seed * 97.0 - t * speed).truncatingRemainder(dividingBy: span)
            let x = (rawX < 0 ? rawX + span : rawX) - 130.0

            // Banded naturally around the bird's flight corridor & mountain crests
            let bandY = foreground
                ? h * (0.34 + 0.36 * (0.5 + 0.5 * sin(seed * 1.9)))
                : h * (0.48 + 0.28 * (0.5 + 0.5 * cos(seed * 1.3)))
            let y = bandY + parallaxY - (foreground ? 38.0 : 14.0) + sin(t * 0.35 + seed) * 10.0

            let puffRadius = foreground
                ? 36.0 + Double(i % 6) * 14.0
                : 48.0 + Double(i % 7) * 16.0

            // Slight vertical squash for sweeping atmospheric cloud wisps
            let rx = puffRadius * 1.85
            let ry = puffRadius * 0.62

            let alpha = foreground
                ? 0.08 + 0.06 * (0.5 + 0.5 * sin(t * 0.4 + seed))
                : 0.12 + 0.08 * (0.5 + 0.5 * cos(t * 0.3 + seed))

            let rect = CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)
            let color = Color.white.opacity(alpha)
            context.fill(
                Path(ellipseIn: rect),
                with: .radialGradient(
                    Gradient(colors: [color, color.opacity(0.35), .clear]),
                    center: CGPoint(x: x, y: y),
                    startRadius: 2,
                    endRadius: rx
                )
            )
        }
    }

    // Graceful articulated silhouette bird with natural wingbeat & pitch
    private func drawBird(
        context: GraphicsContext,
        center: CGPoint,
        scale: Double,
        pitch: Double,
        phase: BreathPhaseKind,
        isRunning: Bool,
        t: TimeInterval,
        journey: Double
    ) {
        var ctx = context
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: .radians(pitch))
        ctx.scaleBy(x: scale, y: scale)

        // Organic wingbeat dynamics based on breath phase
        let flapSpeed: Double
        let flapAmp: Double
        let glideOffset: Double

        if !isRunning {
            flapSpeed = 1.65
            flapAmp = 14.0
            glideOffset = -2.0
        } else {
            switch phase {
            case .inhale:
                flapSpeed = 2.65
                flapAmp = 24.0
                glideOffset = -4.0
            case .topUp:
                flapSpeed = 3.0
                flapAmp = 16.0
                glideOffset = -8.0
            case .hold, .rest:
                flapSpeed = 0.85
                flapAmp = 5.0
                glideOffset = -6.0
            case .exhale:
                flapSpeed = 1.15
                flapAmp = 9.0
                glideOffset = -10.0
            }
        }

        let wingLift = sin(t * flapSpeed) * flapAmp + glideOffset
        let outerFlex = sin(t * flapSpeed - 0.65) * (flapAmp * 0.45)

        let bodyColor = Color(red: lerp(0.06, 0.14, journey), green: lerp(0.10, 0.18, journey), blue: lerp(0.16, 0.24, journey)).opacity(0.95)
        let farWingColor = bodyColor.opacity(0.68)
        let rimHighlight = Color.white.opacity(0.45 + journey * 0.25)

        // Far wing (drawn behind body for depth)
        var farWing = Path()
        farWing.move(to: CGPoint(x: 4, y: -2))
        farWing.addCurve(
            to: CGPoint(x: -18, y: -24 + wingLift * 0.82),
            control1: CGPoint(x: -2, y: -14 + wingLift * 0.35),
            control2: CGPoint(x: -10, y: -22 + wingLift * 0.65)
        )
        farWing.addCurve(
            to: CGPoint(x: -36, y: -18 + wingLift * 0.85 + outerFlex * 0.65),
            control1: CGPoint(x: -24, y: -26 + wingLift * 0.85),
            control2: CGPoint(x: -31, y: -22 + outerFlex * 0.5)
        )
        farWing.addCurve(
            to: CGPoint(x: -10, y: 2),
            control1: CGPoint(x: -26, y: -8 + wingLift * 0.4),
            control2: CGPoint(x: -18, y: -2)
        )
        farWing.closeSubpath()
        ctx.fill(farWing, with: .color(farWingColor))

        // Streamlined body & graceful forked tail
        var body = Path()
        body.move(to: CGPoint(x: 28, y: 0)) // beak tip
        body.addCurve(to: CGPoint(x: 12, y: -6), control1: CGPoint(x: 22, y: -3), control2: CGPoint(x: 16, y: -6))
        body.addCurve(to: CGPoint(x: -16, y: -2), control1: CGPoint(x: 2, y: -6), control2: CGPoint(x: -8, y: -4))
        body.addLine(to: CGPoint(x: -36, y: -8)) // upper tail fork
        body.addCurve(to: CGPoint(x: -26, y: 1), control1: CGPoint(x: -31, y: -4), control2: CGPoint(x: -28, y: -1))
        body.addLine(to: CGPoint(x: -33, y: 7))  // lower tail fork
        body.addCurve(to: CGPoint(x: -14, y: 5), control1: CGPoint(x: -26, y: 6), control2: CGPoint(x: -20, y: 6))
        body.addCurve(to: CGPoint(x: 14, y: 4), control1: CGPoint(x: -2, y: 8), control2: CGPoint(x: 8, y: 6))
        body.addCurve(to: CGPoint(x: 28, y: 0), control1: CGPoint(x: 20, y: 2), control2: CGPoint(x: 24, y: 1))
        body.closeSubpath()
        ctx.fill(body, with: .color(bodyColor))

        // Near primary wing (sweeping, tapered, poetic arc)
        var nearWing = Path()
        nearWing.move(to: CGPoint(x: 6, y: -1))
        nearWing.addCurve(
            to: CGPoint(x: -14, y: -30 + wingLift),
            control1: CGPoint(x: 4, y: -16 + wingLift * 0.45),
            control2: CGPoint(x: -4, y: -28 + wingLift * 0.78)
        )
        nearWing.addCurve(
            to: CGPoint(x: -42, y: -22 + wingLift + outerFlex),
            control1: CGPoint(x: -24, y: -32 + wingLift + outerFlex * 0.4),
            control2: CGPoint(x: -34, y: -28 + wingLift + outerFlex * 0.85)
        )
        nearWing.addCurve(
            to: CGPoint(x: -14, y: 2),
            control1: CGPoint(x: -30, y: -10 + wingLift * 0.55),
            control2: CGPoint(x: -22, y: -2)
        )
        nearWing.closeSubpath()
        ctx.fill(nearWing, with: .color(bodyColor))

        // Subtle sunlit rim highlight along upper wing edge
        var rim = Path()
        rim.move(to: CGPoint(x: 6, y: -1))
        rim.addCurve(
            to: CGPoint(x: -14, y: -30 + wingLift),
            control1: CGPoint(x: 4, y: -16 + wingLift * 0.45),
            control2: CGPoint(x: -4, y: -28 + wingLift * 0.78)
        )
        rim.addCurve(
            to: CGPoint(x: -42, y: -22 + wingLift + outerFlex),
            control1: CGPoint(x: -24, y: -32 + wingLift + outerFlex * 0.4),
            control2: CGPoint(x: -34, y: -28 + wingLift + outerFlex * 0.85)
        )
        ctx.stroke(rim, with: .color(rimHighlight), lineWidth: 1.0)
    }
}
