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

    private let portalSize: CGFloat = 264

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let altitude = Double(max(0.0, min(1.0, (breathScale - 0.62) / 0.42)))
            let journey = isRunning ? sessionProgress : (0.52 + 0.28 * sin(t * 0.08))

            // Gentle, organic left-right soaring drift through the canyon pass
            let sway = sin(t * 0.32)
            let bankRadians = cos(t * 0.32) * (isRunning ? 0.14 : 0.08)
            let headYaw = computeHeadTurn(t: t)
            let phaseColor = currentPhaseColor()

            VStack(spacing: 22) {
                ZStack {
                    // Outer breathing aura halo matching current phase
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    phaseColor.opacity(isRunning ? 0.28 : 0.18),
                                    world.secondaryGlow.opacity(0.10),
                                    .clear
                                ],
                                center: .center,
                                startRadius: portalSize * 0.36,
                                endRadius: portalSize * 0.80
                            )
                        )
                        .frame(width: portalSize * 1.56, height: portalSize * 1.56)
                        .blur(radius: 18)

                    // 1. TRUE FORWARD-MOVING CANYON / MOUNTAIN PASS clipped inside the circle
                    Canvas { context, size in
                        drawCanyonPass(
                            context: context,
                            size: size,
                            t: t,
                            altitude: altitude,
                            journey: journey,
                            sway: sway
                        )
                    }
                    .frame(width: portalSize, height: portalSize)
                    .clipShape(Circle())
                    .overlay {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.28), lineWidth: 1.0)
                    }
                    .shadow(color: Color.black.opacity(0.42), radius: 30, y: 12)

                    // 2. BOLD, LUMINOUS, GLOWING PROGRESS RING + COMET BEAD
                    let ringSize = portalSize + 22
                    // Subtle glass track
                    Circle()
                        .strokeBorder(Color.white.opacity(0.16), lineWidth: 3.5)
                        .frame(width: ringSize, height: ringSize)

                    if isRunning {
                        let p = CGFloat(max(0.002, min(1.0, phaseProgress)))
                        // Soft outer glow behind the progress arc
                        Circle()
                            .trim(from: 0, to: p)
                            .stroke(
                                phaseColor.opacity(0.42),
                                style: StrokeStyle(lineWidth: 10.0, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: ringSize, height: ringSize)
                            .blur(radius: 4.5)

                        // Crisp luminous main arc
                        Circle()
                            .trim(from: 0, to: p)
                            .stroke(
                                phaseColor,
                                style: StrokeStyle(lineWidth: 4.6, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: ringSize, height: ringSize)

                        // Traveling glowing comet bead at the leading edge
                        let angle = (-90.0 + Double(p) * 360.0) * .pi / 180.0
                        let r = ringSize / 2.0
                        Circle()
                            .fill(Color.white)
                            .frame(width: 9, height: 9)
                            .shadow(color: phaseColor, radius: 8)
                            .offset(x: cos(angle) * r, y: sin(angle) * r)
                    }

                    // 3. SLEEK, GRACEFUL, BIG-WING BIRD — UNCLIPPED soaring outside the circle!
                    Canvas { context, size in
                        let w = size.width
                        let h = size.height
                        let birdX = w * 0.50 + sway * 10.0
                        let birdY = h * (isRunning ? (0.58 - altitude * 0.14) : 0.52) + sin(t * 0.85) * 3.5
                        let birdScale = isRunning ? (1.08 - altitude * 0.12) : 1.02

                        drawGracefulBird(
                            context: context,
                            center: CGPoint(x: birdX, y: birdY),
                            scale: birdScale,
                            bankRadians: bankRadians,
                            headYaw: headYaw,
                            phase: phase,
                            isRunning: isRunning,
                            t: t,
                            journey: journey
                        )
                    }
                    .frame(width: 390, height: 280)
                    .allowsHitTesting(false)
                }
                .frame(height: 298)

                // Phase cue + subtle phase pill indicator cleanly below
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
                                .shadow(color: phaseColor.opacity(0.8), radius: 5)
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

    private func currentPhaseColor() -> Color {
        guard isRunning else { return world.accentColor }
        switch phase {
        case .inhale, .topUp:
            return Color(red: 0.72, green: 0.94, blue: 0.90) // luminous sea-glass pearl
        case .hold, .rest:
            return Color(red: 0.99, green: 0.88, blue: 0.64) // warm golden stillness
        case .exhale:
            return Color(red: 0.68, green: 0.82, blue: 0.98) // calm sky-mist blue
        }
    }

    private func computeHeadTurn(t: TimeInterval) -> Double {
        let cycle = t.truncatingRemainder(dividingBy: 15.0)
        if cycle < 3.4 { return 0.0 }
        if cycle < 5.6 { return -sin(((cycle - 3.4) / 2.2) * .pi) }
        if cycle < 9.2 { return 0.0 }
        if cycle < 11.4 { return sin(((cycle - 9.2) / 2.2) * .pi) }
        return 0.0
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * max(0.0, min(1.0, t))
    }

    private func mix(_ c1: (Double, Double, Double), _ c2: (Double, Double, Double), _ t: Double) -> Color {
        Color(red: lerp(c1.0, c2.0, t), green: lerp(c1.1, c2.1, t), blue: lerp(c1.2, c2.2, t))
    }

    // MARK: - Dramatic True-Perspective Canyon Walls + Open Glowing Valley Pass
    private func drawCanyonPass(
        context: GraphicsContext,
        size: CGSize,
        t: TimeInterval,
        altitude: Double,
        journey: Double,
        sway: Double
    ) {
        let w = size.width
        let h = size.height

        // Horizon sits cleanly in the center-lower third so the sky feels huge and open!
        let horizonY = h * (0.48 + altitude * 0.08)
        let vanishX = w * 0.50 + sway * 16.0

        let skyTop: (Double, Double, Double)
        let skyHor: (Double, Double, Double)
        let cliffDark: (Double, Double, Double)
        let cliffMist: (Double, Double, Double)

        switch world {
        case .tidepool:
            skyTop = (lerp(0.06, 0.16, journey), lerp(0.14, 0.34, journey), lerp(0.24, 0.52, journey))
            skyHor = (lerp(0.42, 0.99, journey), lerp(0.58, 0.85, journey), lerp(0.64, 0.72, journey))
            cliffDark = (0.04, 0.09, 0.14)
            cliffMist = (0.28, 0.42, 0.52)
        case .cedar:
            skyTop = (lerp(0.05, 0.19, journey), lerp(0.12, 0.24, journey), lerp(0.13, 0.32, journey))
            skyHor = (lerp(0.40, 0.97, journey), lerp(0.48, 0.68, journey), lerp(0.36, 0.48, journey))
            cliffDark = (0.03, 0.07, 0.06)
            cliffMist = (0.26, 0.36, 0.32)
        case .saltflat:
            skyTop = (lerp(0.04, 0.16, journey), lerp(0.06, 0.20, journey), lerp(0.17, 0.42, journey))
            skyHor = (lerp(0.34, 0.94, journey), lerp(0.36, 0.74, journey), lerp(0.60, 0.82, journey))
            cliffDark = (0.03, 0.04, 0.11)
            cliffMist = (0.24, 0.26, 0.46)
        case .alcove:
            skyTop = (lerp(0.18, 0.34, journey), lerp(0.12, 0.24, journey), lerp(0.16, 0.38, journey))
            skyHor = (lerp(0.76, 1.00, journey), lerp(0.48, 0.84, journey), lerp(0.34, 0.60, journey))
            cliffDark = (0.10, 0.05, 0.04)
            cliffMist = (0.50, 0.30, 0.26)
        }

        let skyTopCol = Color(red: skyTop.0, green: skyTop.1, blue: skyTop.2)
        let skyHorCol = Color(red: skyHor.0, green: skyHor.1, blue: skyHor.2)

        // 1. Wide luminous sky + glowing valley mist floor
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: skyTopCol, location: 0.0),
                    .init(color: mix(skyTop, skyHor, 0.65), location: 0.42),
                    .init(color: skyHorCol, location: 0.56),
                    .init(color: mix(cliffMist, skyHor, 0.45), location: 0.74),
                    .init(color: mix(cliffDark, cliffMist, 0.40), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: 0),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // 2. Radiant sun nestled right in the open gap between the canyon walls
        let sunY = horizonY - 8 - journey * 16
        let sunR = w * 0.12
        context.fill(
            Path(ellipseIn: CGRect(x: vanishX - sunR * 3.8, y: sunY - sunR * 3.8, width: sunR * 7.6, height: sunR * 7.6)),
            with: .radialGradient(
                Gradient(colors: [
                    Color.white.opacity(0.68),
                    skyHorCol.opacity(0.30),
                    .clear
                ]),
                center: CGPoint(x: vanishX, y: sunY),
                startRadius: 4,
                endRadius: sunR * 3.8
            )
        )
        context.fill(
            Path(ellipseIn: CGRect(x: vanishX - sunR, y: sunY - sunR, width: sunR * 2, height: sunR * 2)),
            with: .radialGradient(
                Gradient(colors: [Color.white.opacity(0.96), skyHorCol.opacity(0.75), .clear]),
                center: CGPoint(x: vanishX, y: sunY),
                startRadius: 0,
                endRadius: sunR * 1.1
            )
        )

        // 3. Soft sunlit reflection path down the misty valley floor
        var river = Path()
        river.move(to: CGPoint(x: vanishX - 4, y: horizonY))
        river.addLine(to: CGPoint(x: vanishX + 4, y: horizonY))
        river.addLine(to: CGPoint(x: w * 0.5 + 48, y: h))
        river.addLine(to: CGPoint(x: w * 0.5 - 48, y: h))
        river.closeSubpath()
        context.fill(
            river,
            with: .linearGradient(
                Gradient(colors: [Color.white.opacity(0.34), skyHorCol.opacity(0.10), .clear]),
                startPoint: CGPoint(x: vanishX, y: horizonY),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // 4. Towering Left & Right Canyon Buttresses rushing FORWARD from the horizon!
        // Separate distinct rocky cliff walls on LEFT & RIGHT so the center corridor stays clean & open!
        let cliffPairs = 9
        let travelSpeed = 0.24

        for i in (0..<cliffPairs).reversed() {
            let phaseRaw = (Double(i) / Double(cliffPairs) - t * travelSpeed).truncatingRemainder(dividingBy: 1.0)
            let z = phaseRaw < 0 ? phaseRaw + 1.0 : phaseRaw // 0 = right past camera, 1 = far horizon
            let fog = pow(z, 0.85)
            let scaleFromHorizon = 1.0 / (0.28 + z * 2.2)   // grows dramatically as it rushes toward you!

            let wallColor = mix(cliffDark, cliffMist, fog)
            let gapHalf = 18.0 + (1.0 - z) * 98.0           // canyon opens wide as it approaches camera!
            let wallPeakLift = (34.0 + Double(i % 3) * 14.0) * scaleFromHorizon * (0.65 - altitude * 0.22)
            let wallBaseY = horizonY + (1.0 - z) * (h * 0.54)
            let wallTopY = horizonY - wallPeakLift + (1.0 - z) * 26.0

            // LEFT towering cliff silhouette
            var leftCliff = Path()
            leftCliff.move(to: CGPoint(x: -10, y: wallBaseY + 30))
            leftCliff.addLine(to: CGPoint(x: -10, y: wallTopY - 24 * scaleFromHorizon))
            leftCliff.addLine(to: CGPoint(x: vanishX - gapHalf * 1.15, y: wallTopY))
            leftCliff.addLine(to: CGPoint(x: vanishX - gapHalf * 0.82, y: wallTopY + 18 * scaleFromHorizon))
            leftCliff.addLine(to: CGPoint(x: vanishX - gapHalf * 0.56, y: wallBaseY))
            leftCliff.closeSubpath()
            context.fill(leftCliff, with: .color(wallColor.opacity(0.95 - fog * 0.22)))

            // Sunlit inner face highlight on left cliff
            var leftRim = Path()
            leftRim.move(to: CGPoint(x: vanishX - gapHalf * 1.15, y: wallTopY))
            leftRim.addLine(to: CGPoint(x: vanishX - gapHalf * 0.82, y: wallTopY + 18 * scaleFromHorizon))
            leftRim.addLine(to: CGPoint(x: vanishX - gapHalf * 0.56, y: wallBaseY))
            context.stroke(leftRim, with: .color(skyHorCol.opacity(0.32 + fog * 0.18)), lineWidth: 1.0)

            // RIGHT towering cliff silhouette
            var rightCliff = Path()
            rightCliff.move(to: CGPoint(x: w + 10, y: wallBaseY + 30))
            rightCliff.addLine(to: CGPoint(x: w + 10, y: wallTopY - 28 * scaleFromHorizon))
            rightCliff.addLine(to: CGPoint(x: vanishX + gapHalf * 1.18, y: wallTopY + 4))
            rightCliff.addLine(to: CGPoint(x: vanishX + gapHalf * 0.84, y: wallTopY + 20 * scaleFromHorizon))
            rightCliff.addLine(to: CGPoint(x: vanishX + gapHalf * 0.56, y: wallBaseY))
            rightCliff.closeSubpath()
            context.fill(rightCliff, with: .color(wallColor.opacity(0.95 - fog * 0.22)))

            // Sunlit inner face highlight on right cliff
            var rightRim = Path()
            rightRim.move(to: CGPoint(x: vanishX + gapHalf * 1.18, y: wallTopY + 4))
            rightRim.addLine(to: CGPoint(x: vanishX + gapHalf * 0.84, y: wallTopY + 20 * scaleFromHorizon))
            rightRim.addLine(to: CGPoint(x: vanishX + gapHalf * 0.56, y: wallBaseY))
            context.stroke(rightRim, with: .color(skyHorCol.opacity(0.32 + fog * 0.18)), lineWidth: 1.0)
        }

        // 5. Radial Forward-Streaming Wind Wisps & Soft Mist Puffs (gives unmistakable forward flight!)
        let wispCount = 26
        for i in 0..<wispCount {
            let seed = Double(i) * 2.39996
            let z = (t * 0.42 + Double(i) / Double(wispCount)).truncatingRemainder(dividingBy: 1.0)
            let angle = seed * 1.7
            let distStart = 8.0 + z * z * (w * 0.72)
            let distEnd = distStart + 10.0 + z * 34.0

            let p1 = CGPoint(x: vanishX + cos(angle) * distStart, y: horizonY + sin(angle) * distStart * 0.62)
            let p2 = CGPoint(x: vanishX + cos(angle) * distEnd, y: horizonY + sin(angle) * distEnd * 0.62)

            let alpha = sin(z * .pi) * 0.34
            var streak = Path()
            streak.move(to: p1)
            streak.addLine(to: p2)
            context.stroke(
                streak,
                with: .color(Color.white.opacity(alpha)),
                style: StrokeStyle(lineWidth: 0.7 + z * 1.4, lineCap: .round)
            )
        }
    }

    // MARK: - Sleek, Graceful, Matte-Silhouette Rear-View Bird (NO bowling-pin body, NO shiny dot head!)
    private func drawGracefulBird(
        context: GraphicsContext,
        center: CGPoint,
        scale: Double,
        bankRadians: Double,
        headYaw: Double,
        phase: BreathPhaseKind,
        isRunning: Bool,
        t: TimeInterval,
        journey: Double
    ) {
        var ctx = context
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: .radians(bankRadians))
        ctx.scaleBy(x: scale, y: scale)

        // Slow, hypnotic soaring wingbeat choreography
        let flapSpeed: Double
        let flapAmp: Double
        let sweepBack: Double

        if !isRunning {
            flapSpeed = 1.25
            flapAmp = 15.0
            sweepBack = 16.0
        } else {
            switch phase {
            case .inhale:
                flapSpeed = 1.70
                flapAmp = 24.0
                sweepBack = 10.0
            case .topUp:
                flapSpeed = 2.00
                flapAmp = 16.0
                sweepBack = 14.0
            case .hold, .rest:
                flapSpeed = 0.60
                flapAmp = 4.5
                sweepBack = 20.0
            case .exhale:
                flapSpeed = 0.85
                flapAmp = 9.0
                sweepBack = 26.0
            }
        }

        // Smooth wave from inner shoulder -> arched elbow -> gracefully swept wingtips
        let elbowY = sin(t * flapSpeed) * (flapAmp * 0.52) - 8.0
        let tipY = sin(t * flapSpeed - 0.75) * flapAmp + sweepBack * 0.35 - 14.0

        // Clean matte deep-charcoal silhouette (NO shiny metallic sphere gradients!)
        let silhouette = Color(red: 0.07, green: 0.11, blue: 0.16)
        let innerShade = Color(red: 0.14, green: 0.20, blue: 0.27)
        let sunlitEdge = Color(red: 1.0, green: 0.94, blue: 0.82).opacity(0.68 + journey * 0.24)

        // Wide, sleek, continuous swept-wing gull/falcon silhouette flying AWAY toward the horizon!
        var bird = Path()
        let headX = headYaw * 4.0

        // Start cleanly at back-top of sleek tucked head (integrated smoothly into shoulders!)
        bird.move(to: CGPoint(x: headX, y: -11.0))

        // RIGHT wing leading edge -> sweeping gracefully outward past the circle rim
        bird.addCurve(
            to: CGPoint(x: 58.0, y: elbowY - 6.0),
            control1: CGPoint(x: 16.0 + headX * 0.3, y: -10.0),
            control2: CGPoint(x: 34.0, y: elbowY - 12.0)
        )
        bird.addCurve(
            to: CGPoint(x: 146.0, y: tipY + sweepBack * 0.25),
            control1: CGPoint(x: 92.0, y: elbowY - 4.0),
            control2: CGPoint(x: 122.0, y: tipY - 6.0)
        )
        // RIGHT wing gracefully scalloped trailing edge -> sleek tapered body waist
        bird.addCurve(
            to: CGPoint(x: 68.0, y: elbowY + 12.0),
            control1: CGPoint(x: 126.0, y: tipY + 14.0),
            control2: CGPoint(x: 96.0, y: elbowY + 14.0)
        )
        bird.addCurve(
            to: CGPoint(x: 8.5, y: 12.0),
            control1: CGPoint(x: 40.0, y: elbowY + 12.0),
            control2: CGPoint(x: 20.0, y: 8.0)
        )
        // Graceful slender forked tail (horizontal swallow/tern grace!)
        bird.addLine(to: CGPoint(x: 16.0, y: 27.0))
        bird.addQuadCurve(to: CGPoint(x: 0.0, y: 20.0), control: CGPoint(x: 6.0, y: 24.0))
        bird.addQuadCurve(to: CGPoint(x: -16.0, y: 27.0), control: CGPoint(x: -6.0, y: 24.0))
        bird.addLine(to: CGPoint(x: -8.5, y: 12.0))

        // LEFT wing trailing edge -> swept wingtip outside circle rim
        bird.addCurve(
            to: CGPoint(x: -68.0, y: elbowY + 12.0),
            control1: CGPoint(x: -20.0, y: 8.0),
            control2: CGPoint(x: -40.0, y: elbowY + 12.0)
        )
        bird.addCurve(
            to: CGPoint(x: -146.0, y: tipY + sweepBack * 0.25),
            control1: CGPoint(x: -96.0, y: elbowY + 14.0),
            control2: CGPoint(x: -126.0, y: tipY + 14.0)
        )
        // LEFT wing leading edge -> tucked smoothly back into head
        bird.addCurve(
            to: CGPoint(x: -58.0, y: elbowY - 6.0),
            control1: CGPoint(x: -122.0, y: tipY - 6.0),
            control2: CGPoint(x: -92.0, y: elbowY - 4.0)
        )
        bird.addCurve(
            to: CGPoint(x: headX, y: -11.0),
            control1: CGPoint(x: -34.0, y: elbowY - 12.0),
            control2: CGPoint(x: -16.0 + headX * 0.3, y: -10.0)
        )
        bird.closeSubpath()

        // Subtle atmospheric matte shading (light catches the back softly — NO shiny chrome!)
        ctx.fill(
            bird,
            with: .linearGradient(
                Gradient(colors: [innerShade, silhouette]),
                startPoint: CGPoint(x: 0, y: -16),
                endPoint: CGPoint(x: 0, y: 28)
            )
        )

        // Delicate sunlit sunrise rim highlight tracing only the upper leading edge!
        var topRim = Path()
        topRim.move(to: CGPoint(x: -146.0, y: tipY + sweepBack * 0.25))
        topRim.addCurve(
            to: CGPoint(x: -58.0, y: elbowY - 6.0),
            control1: CGPoint(x: -122.0, y: tipY - 6.0),
            control2: CGPoint(x: -92.0, y: elbowY - 4.0)
        )
        topRim.addCurve(
            to: CGPoint(x: headX, y: -11.0),
            control1: CGPoint(x: -34.0, y: elbowY - 12.0),
            control2: CGPoint(x: -16.0 + headX * 0.3, y: -10.0)
        )
        topRim.addCurve(
            to: CGPoint(x: 58.0, y: elbowY - 6.0),
            control1: CGPoint(x: 16.0 + headX * 0.3, y: -10.0),
            control2: CGPoint(x: 34.0, y: elbowY - 12.0)
        )
        topRim.addCurve(
            to: CGPoint(x: 146.0, y: tipY + sweepBack * 0.25),
            control1: CGPoint(x: 92.0, y: elbowY - 4.0),
            control2: CGPoint(x: 122.0, y: tipY - 6.0)
        )
        ctx.stroke(topRim, with: .color(sunlitEdge), lineWidth: 1.35)

        // Tiny subtle beak silhouette peeking gently left or right when glancing around
        if abs(headYaw) > 0.28 {
            let dir = headYaw > 0 ? 1.0 : -1.0
            var beak = Path()
            beak.move(to: CGPoint(x: headX + dir * 2.5, y: -10.5))
            beak.addLine(to: CGPoint(x: headX + dir * (6.0 + abs(headYaw) * 5.0), y: -8.5))
            beak.addLine(to: CGPoint(x: headX + dir * 2.5, y: -7.5))
            beak.closeSubpath()
            ctx.fill(beak, with: .color(sunlitEdge.opacity(0.88)))
        }
    }
}
