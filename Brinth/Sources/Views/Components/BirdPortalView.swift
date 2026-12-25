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

    private let portalSize: CGFloat = 258

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let altitude = Double(max(0.0, min(1.0, (breathScale - 0.62) / 0.42)))
            let journey = isRunning ? sessionProgress : (0.48 + 0.30 * sin(t * 0.08))

            // Gentle winding canyon path steers both the ravine AND the bird's graceful banking!
            let turnSlope = cos(t * 0.28) * 0.65 + cos(t * 0.13) * 0.35
            let bankRadians = turnSlope * (isRunning ? 0.18 : 0.11)
            let headYaw = computeHeadTurn(t: t)
            let pitchShift = computePitch(phase: phase, phaseProgress: phaseProgress, isRunning: isRunning)

            VStack(spacing: 24) {
                ZStack {
                    // Ambient outer glow behind portal
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    world.accentColor.opacity(0.24 + 0.16 * altitude),
                                    world.secondaryGlow.opacity(0.14),
                                    .clear
                                ],
                                center: .center,
                                startRadius: portalSize * 0.28,
                                endRadius: portalSize * 0.78
                            )
                        )
                        .frame(width: portalSize * 1.5, height: portalSize * 1.5)
                        .blur(radius: 16)

                    // 1. TRUE 3D PERSPECTIVE CANYON / MOUNTAIN PASS clipped inside the circular glass portal
                    Canvas { context, size in
                        draw3DCanyonWorld(
                            context: context,
                            size: size,
                            t: t,
                            altitude: altitude,
                            journey: journey
                        )
                    }
                    .frame(width: portalSize, height: portalSize)
                    .clipShape(Circle())
                    .overlay {
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.58),
                                        world.accentColor.opacity(0.26),
                                        Color.white.opacity(0.10),
                                        Color.white.opacity(0.40)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.2
                            )
                    }
                    .shadow(color: Color.black.opacity(0.38), radius: 28, y: 12)

                    // 2. Subtle outer guide ring + smooth progress arc around the circle
                    Circle()
                        .strokeBorder(Color.white.opacity(0.14), lineWidth: 1.2)
                        .frame(width: portalSize + 18, height: portalSize + 18)

                    Circle()
                        .trim(from: 0, to: isRunning ? CGFloat(phaseProgress) : 1.0)
                        .stroke(
                            world.accentColor.opacity(isRunning ? 0.94 : 0.30),
                            style: StrokeStyle(lineWidth: 2.6, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: portalSize + 18, height: portalSize + 18)

                    // 3. HERO BIG-WING BIRD — UNCLIPPED so wingtips soar gracefully OUTSIDE the circle!
                    Canvas { context, size in
                        let w = size.width
                        let h = size.height
                        let center = CGPoint(
                            x: w * 0.50 + turnSlope * 10.0,
                            y: h * (isRunning ? (0.58 - altitude * 0.16) : 0.52) + sin(t * 0.85) * 4.5
                        )
                        let wingScale = (isRunning ? (1.16 - altitude * 0.14) : 1.08)

                        drawHeroRearViewBird(
                            context: context,
                            center: center,
                            scale: wingScale,
                            pitch: pitchShift,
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
                .frame(height: 290)

                // Minimal phase cue cleanly beneath the circle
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

    // MARK: - Motion Choreography
    private func computeHeadTurn(t: TimeInterval) -> Double {
        let cycle = t.truncatingRemainder(dividingBy: 15.0)
        if cycle < 3.2 { return 0.0 }
        if cycle < 5.6 { return -sin(((cycle - 3.2) / 2.4) * .pi) }
        if cycle < 9.0 { return 0.0 }
        if cycle < 11.4 { return sin(((cycle - 9.0) / 2.4) * .pi) }
        return 0.0
    }

    private func computePitch(phase: BreathPhaseKind, phaseProgress: Double, isRunning: Bool) -> Double {
        guard isRunning else { return 0.0 }
        let bell = sin(phaseProgress * .pi)
        switch phase {
        case .inhale: return -0.18 * bell
        case .topUp: return -0.12
        case .hold, .rest: return 0.0
        case .exhale: return 0.16 * bell
        }
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * max(0.0, min(1.0, t))
    }

    private func mix(_ c1: (Double, Double, Double), _ c2: (Double, Double, Double), _ t: Double) -> Color {
        Color(red: lerp(c1.0, c2.0, t), green: lerp(c1.1, c2.1, t), blue: lerp(c1.2, c2.2, t))
    }

    // MARK: - World Palettes (Deep Ravine -> Luminous Horizon Sunrise)
    private func worldPalette(journey: Double) -> (skyTop: (Double, Double, Double), skyHorizon: (Double, Double, Double), ridgeFar: (Double, Double, Double), ridgeNear: (Double, Double, Double)) {
        switch world {
        case .tidepool:
            return (
                skyTop: (lerp(0.05, 0.14, journey), lerp(0.11, 0.28, journey), lerp(0.20, 0.44, journey)),
                skyHorizon: (lerp(0.36, 0.98, journey), lerp(0.50, 0.82, journey), lerp(0.56, 0.68, journey)),
                ridgeFar: (lerp(0.22, 0.56, journey), lerp(0.32, 0.58, journey), lerp(0.42, 0.64, journey)),
                ridgeNear: (0.04, 0.08, 0.13)
            )
        case .cedar:
            return (
                skyTop: (lerp(0.05, 0.18, journey), lerp(0.11, 0.22, journey), lerp(0.12, 0.30, journey)),
                skyHorizon: (lerp(0.38, 0.96, journey), lerp(0.45, 0.66, journey), lerp(0.34, 0.46, journey)),
                ridgeFar: (lerp(0.20, 0.48, journey), lerp(0.29, 0.38, journey), lerp(0.26, 0.36, journey)),
                ridgeNear: (0.03, 0.06, 0.05)
            )
        case .saltflat:
            return (
                skyTop: (lerp(0.03, 0.14, journey), lerp(0.05, 0.18, journey), lerp(0.14, 0.38, journey)),
                skyHorizon: (lerp(0.32, 0.92, journey), lerp(0.34, 0.72, journey), lerp(0.56, 0.78, journey)),
                ridgeFar: (lerp(0.19, 0.46, journey), lerp(0.22, 0.40, journey), lerp(0.40, 0.58, journey)),
                ridgeNear: (0.03, 0.04, 0.10)
            )
        case .alcove:
            return (
                skyTop: (lerp(0.16, 0.32, journey), lerp(0.10, 0.23, journey), lerp(0.14, 0.36, journey)),
                skyHorizon: (lerp(0.72, 0.99, journey), lerp(0.46, 0.82, journey), lerp(0.34, 0.58, journey)),
                ridgeFar: (lerp(0.46, 0.68, journey), lerp(0.28, 0.46, journey), lerp(0.26, 0.42, journey)),
                ridgeNear: (0.09, 0.05, 0.04)
            )
        }
    }

    // MARK: - True 3D Perspective Canyon & Mountain Pass Engine
    private func draw3DCanyonWorld(context: GraphicsContext, size: CGSize, t: TimeInterval, altitude: Double, journey: Double) {
        let w = size.width
        let h = size.height
        let pal = worldPalette(journey: journey)

        // Horizon lifts/drops dynamically with your breath altitude!
        let horizonY = h * (0.42 + altitude * 0.14)
        let skyTopCol = Color(red: pal.skyTop.0, green: pal.skyTop.1, blue: pal.skyTop.2)
        let skyHorCol = Color(red: pal.skyHorizon.0, green: pal.skyHorizon.1, blue: pal.skyHorizon.2)

        // 1. Evolving Sky Gradient
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: skyTopCol, location: 0.0),
                    .init(color: mix(pal.skyTop, pal.skyHorizon, 0.55), location: 0.34),
                    .init(color: skyHorCol, location: 0.56),
                    .init(color: Color(red: pal.ridgeNear.0, green: pal.ridgeNear.1, blue: pal.ridgeNear.2), location: 1.0)
                ]),
                startPoint: CGPoint(x: w * 0.5, y: 0),
                endPoint: CGPoint(x: w * 0.5, y: h)
            )
        )

        // 2. Radiant Sunrise Disc & Atmospheric Corona peeking down the mountain pass
        let sunX = w * 0.50 + sin(t * 0.28) * 14.0
        let sunY = horizonY - h * (0.02 + journey * 0.08)
        let sunR = w * 0.11
        let haloR = sunR * (3.6 + 0.14 * sin(t * 0.6))
        context.fill(
            Path(ellipseIn: CGRect(x: sunX - haloR, y: sunY - haloR, width: haloR * 2, height: haloR * 2)),
            with: .radialGradient(
                Gradient(colors: [
                    Color(red: 1.0, green: 0.96, blue: 0.86).opacity(0.68 + journey * 0.18),
                    skyHorCol.opacity(0.32),
                    .clear
                ]),
                center: CGPoint(x: sunX, y: sunY),
                startRadius: sunR * 0.2,
                endRadius: haloR
            )
        )
        context.fill(
            Path(ellipseIn: CGRect(x: sunX - sunR, y: sunY - sunR, width: sunR * 2, height: sunR * 2)),
            with: .radialGradient(
                Gradient(colors: [Color.white.opacity(0.96), skyHorCol.opacity(0.70), .clear]),
                center: CGPoint(x: sunX, y: sunY),
                startRadius: 0,
                endRadius: sunR * 1.1
            )
        )

        // 3. 3D Forward-Rushing Ravine / Mountain Pass Slices (far -> near)
        let sliceCount = 18
        let travelSpeed = 0.22
        let cameraY = 0.22 + altitude * 0.42   // climbing lifts camera above ravine walls!

        for i in (0..<sliceCount).reversed() {
            // Smooth continuous z progression from horizon (1.0) toward camera (0.0)
            let rawPhase = (Double(i) / Double(sliceCount) - t * travelSpeed).truncatingRemainder(dividingBy: 1.0)
            let zNorm = rawPhase < 0 ? rawPhase + 1.0 : rawPhase
            // Quadratic curve clusters detail naturally near the horizon
            let depth = 0.06 + zNorm * zNorm * 1.65
            let invZ = 1.0 / depth

            // Continuous world coordinate so ridges keep their distinct silhouette as they rush past!
            let sliceWorldID = floor(t * travelSpeed * Double(sliceCount)) + Double(i)
            let curveX = (sin(t * 0.28 + zNorm * 2.2) * 0.22) * (1.0 - zNorm * 0.4)

            let fog = pow(zNorm, 0.78)
            let sliceColor = mix(pal.ridgeNear, pal.ridgeFar, fog)
            let rimColor = skyHorCol.opacity(0.18 + fog * 0.34)

            var ridgePath = Path()
            let steps = 40
            let valleyWidth = 0.28 + 0.16 * sin(sliceWorldID * 0.37)
            let leftHeightBase = 0.44 + 0.22 * sin(sliceWorldID * 0.53 + 1.1)
            let rightHeightBase = 0.46 + 0.22 * cos(sliceWorldID * 0.47 + 2.4)

            ridgePath.move(to: CGPoint(x: -10, y: h + 10))

            var crestPoints: [CGPoint] = []
            for s in 0...steps {
                let u = (Double(s) / Double(steps)) * 2.0 - 1.0  // -1 (left wall) ... 0 (ravine floor) ... +1 (right wall)
                let distFromCenter = abs(u - curveX)

                // True dramatic canyon wall profile: flat misty valley floor -> sweeping steep alpine walls
                let wallFactor = max(0.0, (distFromCenter - valleyWidth * 0.55) / (1.0 - valleyWidth * 0.55))
                let wallHeight = pow(wallFactor, 1.45) * (u < curveX ? leftHeightBase : rightHeightBase)
                let cragNoise =
                    sin(u * 9.5 + sliceWorldID * 0.71) * 0.055 * (0.4 + wallFactor) +
                    cos(u * 18.0 - sliceWorldID * 1.13) * 0.025 * wallFactor
                let worldY = (wallHeight + cragNoise) - cameraY

                let screenX = w * 0.5 + (u - curveX * 0.3) * (w * 0.62) * invZ * 0.48
                let screenY = horizonY - worldY * (h * 0.52) * invZ * 0.42
                let pt = CGPoint(x: screenX, y: screenY)
                ridgePath.addLine(to: pt)
                crestPoints.append(pt)
            }

            ridgePath.addLine(to: CGPoint(x: w + 10, y: h + 10))
            ridgePath.closeSubpath()

            context.fill(ridgePath, with: .color(sliceColor.opacity(0.96 - fog * 0.14)))

            // Soft backlit golden rim tracing the mountain ridge crest
            if crestPoints.count > 1 {
                var crest = Path()
                crest.move(to: crestPoints[0])
                for pt in crestPoints.dropFirst() {
                    crest.addLine(to: pt)
                }
                context.stroke(crest, with: .color(rimColor), lineWidth: 0.75 + (1.0 - fog) * 0.9)
            }

            // Shimmering mist band settled inside the valley floor between ridges
            if i % 2 == 0 {
                let mistY = horizonY + cameraY * (h * 0.36) * invZ * 0.42 + 6
                let mistH = 14.0 + (1.0 - fog) * 28.0
                context.fill(
                    Path(ellipseIn: CGRect(x: w * 0.5 + curveX * 36 - w * 0.45, y: mistY - mistH * 0.5, width: w * 0.9, height: mistH)),
                    with: .radialGradient(
                        Gradient(colors: [skyHorCol.opacity(0.14 + (1.0 - fog) * 0.06), .clear]),
                        center: CGPoint(x: w * 0.5 + curveX * 36, y: mistY),
                        startRadius: 4,
                        endRadius: w * 0.48
                    )
                )
            }
        }

        // 4. 3D Forward-Streaming Mist Puffs & Light Motes rushing past the camera!
        let puffCount = 22
        for i in 0..<puffCount {
            let seed = Double(i) * 3.17
            let z = (t * 0.30 + seed * 0.19).truncatingRemainder(dividingBy: 1.0)
            let depth = 0.08 + (1.0 - z) * 1.45
            let inv = 1.0 / depth
            let sideX = sin(seed * 2.3) * 0.85
            let elevY = cos(seed * 1.7) * 0.35 + (altitude - 0.5) * 0.28

            let sx = w * 0.5 + sideX * w * 0.38 * inv
            let sy = horizonY - elevY * h * 0.28 * inv + z * 16.0
            let rx = (12.0 + z * 58.0)
            let ry = rx * 0.36
            let alpha = sin(z * .pi) * 0.16

            context.fill(
                Path(ellipseIn: CGRect(x: sx - rx, y: sy - ry, width: rx * 2, height: ry * 2)),
                with: .radialGradient(
                    Gradient(colors: [Color.white.opacity(alpha), .clear]),
                    center: CGPoint(x: sx, y: sy),
                    startRadius: 1,
                    endRadius: rx
                )
            )
        }
    }

    // MARK: - Hero Big-Wing Rear-View Bird (wings sweep OUTSIDE the circle!)
    private func drawHeroRearViewBird(
        context: GraphicsContext,
        center: CGPoint,
        scale: Double,
        pitch: Double,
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
        ctx.scaleBy(x: scale, y: scale * (1.0 - pitch * 0.45))

        // Slow, majestic albatross/eagle wingbeat physics
        let flapSpeed: Double
        let flapAmp: Double
        let dihedral: Double
        let tailFan: Double

        if !isRunning {
            flapSpeed = 1.25
            flapAmp = 14.0
            dihedral = -10.0
            tailFan = 1.0
        } else {
            switch phase {
            case .inhale:
                flapSpeed = 1.75
                flapAmp = 26.0
                dihedral = -8.0
                tailFan = 0.88
            case .topUp:
                flapSpeed = 2.1
                flapAmp = 18.0
                dihedral = -14.0
                tailFan = 0.84
            case .hold, .rest:
                flapSpeed = 0.65
                flapAmp = 5.0
                dihedral = -16.0
                tailFan = 1.04
            case .exhale:
                flapSpeed = 0.85
                flapAmp = 10.0
                dihedral = -4.0
                tailFan = 1.18
            }
        }

        // True wave propagation: shoulder -> wrist -> swept primary wingtips lag gracefully!
        let shoulderY = sin(t * flapSpeed) * (flapAmp * 0.48)
        let wristY = sin(t * flapSpeed - 0.55) * flapAmp + dihedral
        let tipY = sin(t * flapSpeed - 1.15) * (flapAmp * 1.28) + dihedral * 1.1

        let darkSlate = mix((0.06, 0.09, 0.14), (0.11, 0.12, 0.18), journey)
        let midSlate = mix((0.18, 0.23, 0.30), (0.30, 0.27, 0.32), journey)
        let sunlitBack = mix((0.52, 0.58, 0.66), (0.86, 0.78, 0.70), journey)
        let goldRim = Color(red: 1.0, green: 0.93, blue: 0.78).opacity(0.75 + journey * 0.22)

        // Hero wide wings (~340pt total wingspan!) sweeping cleanly past the circular rim
        for side in [-1.0, 1.0] {
            // Slotted soaring wingtip feathers (classic eagle/albatross rear profile!)
            let tipSlots = 6
            for f in 0..<tipSlots {
                let frac = Double(f) / Double(tipSlots - 1)
                let rootX = side * (112.0 - frac * 14.0)
                let rootY = tipY * 0.72 + wristY * 0.28 + frac * 12.0
                let endX = side * (152.0 - frac * 18.0)
                let endY = tipY - 8.0 + frac * 22.0

                var slot = Path()
                slot.move(to: CGPoint(x: rootX, y: rootY - 2.4))
                slot.addQuadCurve(
                    to: CGPoint(x: endX, y: endY),
                    control: CGPoint(x: (rootX + endX) * 0.5, y: (rootY + endY) * 0.5 - 3.0)
                )
                slot.addQuadCurve(
                    to: CGPoint(x: rootX, y: rootY + 3.2),
                    control: CGPoint(x: (rootX + endX) * 0.5 - side * 4.0, y: (rootY + endY) * 0.5 + 3.5)
                )
                slot.closeSubpath()
                ctx.fill(slot, with: .color(darkSlate.opacity(0.96)))
                ctx.stroke(slot, with: .color(goldRim.opacity(0.28)), lineWidth: 0.45)
            }

            // Swept graceful airfoil wing (broad inner arm, arched wrist, tapering outer hand!)
            var wing = Path()
            // Leading edge forward sweep (reads unmistakably as flying AWAY from camera!)
            wing.move(to: CGPoint(x: side * 8.0, y: -6.0 + shoulderY * 0.3))
            wing.addCurve(
                to: CGPoint(x: side * 66.0, y: wristY - 11.0),
                control1: CGPoint(x: side * 26.0, y: -15.0 + shoulderY),
                control2: CGPoint(x: side * 48.0, y: wristY - 18.0)
            )
            wing.addCurve(
                to: CGPoint(x: side * 136.0, y: tipY - 6.0),
                control1: CGPoint(x: side * 90.0, y: wristY - 12.0),
                control2: CGPoint(x: side * 118.0, y: tipY - 10.0)
            )
            // Swept trailing edge curving smoothly back toward tail root
            wing.addCurve(
                to: CGPoint(x: side * 68.0, y: wristY + 14.0),
                control1: CGPoint(x: side * 120.0, y: tipY + 12.0),
                control2: CGPoint(x: side * 92.0, y: wristY + 16.0)
            )
            wing.addCurve(
                to: CGPoint(x: side * 10.0, y: 12.0 + shoulderY * 0.2),
                control1: CGPoint(x: side * 42.0, y: wristY + 14.0),
                control2: CGPoint(x: side * 22.0, y: 15.0 + shoulderY * 0.4)
            )
            wing.closeSubpath()

            ctx.fill(
                wing,
                with: .linearGradient(
                    Gradient(colors: [sunlitBack, midSlate, darkSlate]),
                    startPoint: CGPoint(x: side * 24, y: wristY - 16),
                    endPoint: CGPoint(x: side * 104, y: wristY + 18)
                )
            )

            // Luminous sunlit top edge catching the sunrise ahead
            var leadingEdge = Path()
            leadingEdge.move(to: CGPoint(x: side * 8.0, y: -6.0 + shoulderY * 0.3))
            leadingEdge.addCurve(
                to: CGPoint(x: side * 66.0, y: wristY - 11.0),
                control1: CGPoint(x: side * 26.0, y: -15.0 + shoulderY),
                control2: CGPoint(x: side * 48.0, y: wristY - 18.0)
            )
            leadingEdge.addCurve(
                to: CGPoint(x: side * 136.0, y: tipY - 6.0),
                control1: CGPoint(x: side * 90.0, y: wristY - 12.0),
                control2: CGPoint(x: side * 118.0, y: tipY - 10.0)
            )
            ctx.stroke(leadingEdge, with: .color(goldRim), lineWidth: 1.25)
        }

        // Crisp wedge/fanned eagle tail trailing smoothly toward the viewer
        var tail = Path()
        tail.move(to: CGPoint(x: -5.5, y: 10.0 + shoulderY * 0.2))
        tail.addLine(to: CGPoint(x: -18.0 * tailFan, y: 34.0 + shoulderY * 0.25))
        tail.addQuadCurve(
            to: CGPoint(x: 18.0 * tailFan, y: 34.0 + shoulderY * 0.25),
            control: CGPoint(x: 0, y: 40.0 + shoulderY * 0.25)
        )
        tail.addLine(to: CGPoint(x: 5.5, y: 10.0 + shoulderY * 0.2))
        tail.closeSubpath()
        ctx.fill(tail, with: .color(darkSlate.opacity(0.96)))
        ctx.stroke(tail, with: .color(goldRim.opacity(0.26)), lineWidth: 0.6)

        // Sleek tapered dorsal torso (NOT a fat egg — real aerodynamic silhouette!)
        var torso = Path()
        torso.move(to: CGPoint(x: 0, y: -13.0 + shoulderY * 0.2))
        torso.addCurve(
            to: CGPoint(x: 10.0, y: 2.0 + shoulderY * 0.2),
            control1: CGPoint(x: 8.0, y: -10.0 + shoulderY * 0.2),
            control2: CGPoint(x: 11.0, y: -4.0 + shoulderY * 0.2)
        )
        torso.addCurve(
            to: CGPoint(x: 0, y: 16.0 + shoulderY * 0.2),
            control1: CGPoint(x: 9.0, y: 10.0 + shoulderY * 0.2),
            control2: CGPoint(x: 4.0, y: 16.0 + shoulderY * 0.2)
        )
        torso.addCurve(
            to: CGPoint(x: -10.0, y: 2.0 + shoulderY * 0.2),
            control1: CGPoint(x: -4.0, y: 16.0 + shoulderY * 0.2),
            control2: CGPoint(x: -9.0, y: 10.0 + shoulderY * 0.2)
        )
        torso.addCurve(
            to: CGPoint(x: 0, y: -13.0 + shoulderY * 0.2),
            control1: CGPoint(x: -11.0, y: -4.0 + shoulderY * 0.2),
            control2: CGPoint(x: -8.0, y: -10.0 + shoulderY * 0.2)
        )
        torso.closeSubpath()
        ctx.fill(
            torso,
            with: .linearGradient(
                Gradient(colors: [sunlitBack, midSlate, darkSlate]),
                startPoint: CGPoint(x: 0, y: -13),
                endPoint: CGPoint(x: 0, y: 16)
            )
        )

        // Subtle head & neck extending forward, glancing gently left and right!
        let headX = headYaw * 4.5
        let headY = -17.5 + shoulderY * 0.22 + abs(headYaw) * 0.6
        if abs(headYaw) > 0.22 {
            let dir = headYaw > 0 ? 1.0 : -1.0
            var beak = Path()
            beak.move(to: CGPoint(x: headX + dir * 4.2, y: headY - 1.6))
            beak.addLine(to: CGPoint(x: headX + dir * (6.2 + abs(headYaw) * 4.8), y: headY + 0.2))
            beak.addLine(to: CGPoint(x: headX + dir * 4.2, y: headY + 2.0))
            beak.closeSubpath()
            ctx.fill(beak, with: .color(Color(red: 0.94, green: 0.78, blue: 0.46)))
        }
        let headRect = CGRect(x: headX - 5.6, y: headY - 5.2, width: 11.2, height: 10.6)
        ctx.fill(
            Path(ellipseIn: headRect),
            with: .radialGradient(
                Gradient(colors: [sunlitBack, midSlate, darkSlate]),
                center: CGPoint(x: headX, y: headY - 2.0),
                startRadius: 1,
                endRadius: 8
            )
        )
    }
}
