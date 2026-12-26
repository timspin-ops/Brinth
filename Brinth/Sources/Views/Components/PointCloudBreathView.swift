import SwiftUI

enum SacredGeometryForm: Int, CaseIterable {
    case seedSphere = 0
    case torusVortex
    case flowerOfLife
    case doubleHelix
    case lotusMandala
    case metatronRing
    case starTetrahedron
    case galaxySpiral
    case lissajousOrb
    case sacredPyramid
    case roseCurve5
    case rippleWaves
    case trefoilKnot
    case mobiusRibbon
    case hexLattice
    case sunburstRays
    case hourglassVortex
    case petalVortex
    case atomicShells
    case octahedron
    case cinquefoilKnot
    case crownWave
    case supernovaShell
    case infinityGate

    var title: String {
        switch self {
        case .seedSphere: return "Seed Sphere"
        case .torusVortex: return "Torus Vortex"
        case .flowerOfLife: return "Flower of Life"
        case .doubleHelix: return "Double Helix"
        case .lotusMandala: return "Lotus Mandala"
        case .metatronRing: return "Metatron Ring"
        case .starTetrahedron: return "Star Merkaba"
        case .galaxySpiral: return "Galaxy Spiral"
        case .lissajousOrb: return "Lissajous Cage"
        case .sacredPyramid: return "Apex Pyramid"
        case .roseCurve5: return "Rose Harmonic"
        case .rippleWaves: return "Standing Waves"
        case .trefoilKnot: return "Trefoil Knot"
        case .mobiusRibbon: return "Mobius Ribbon"
        case .hexLattice: return "Honeycomb Field"
        case .sunburstRays: return "Solar Rays"
        case .hourglassVortex: return "Time Vortex"
        case .petalVortex: return "Petal Bloom"
        case .atomicShells: return "Orbital Shells"
        case .octahedron: return "Crystal Lattice"
        case .cinquefoilKnot: return "Cinquefoil Star"
        case .crownWave: return "Crown Wave"
        case .supernovaShell: return "Supernova Shell"
        case .infinityGate: return "Infinity Gate"
        }
    }
}

private struct Vec3 {
    var x: Double
    var y: Double
    var z: Double
}

struct PointCloudBreathView: View {
    let breathScale: CGFloat          // ~0.62 (exhaled/empty) ... ~1.06 (inhaled/full)
    let phase: BreathPhaseKind
    let phaseLabel: String
    let subtitle: String
    let isRunning: Bool
    let phaseProgress: Double
    let cycleCount: Int
    let world: SanctuaryWorld

    private let particleCount = 680

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let fill = computeFillAmount(t: t)
            let phaseColor = currentPhaseColor()

            // Smoothly morph between successive sacred geometric patterns each breath cycle
            // (and slowly even when idle so the preview screen feels alive!)
            let formProgress = isRunning
                ? Double(cycleCount) + phaseProgress * 0.45
                : t * 0.14
            let allForms = SacredGeometryForm.allCases
            let totalForms = allForms.count
            let idxA = Int(floor(formProgress)) % totalForms
            let idxB = (idxA + 1) % totalForms
            let rawBlend = formProgress - floor(formProgress)
            // Smooth S-curve transition with lingering dwell time on each pure form
            let morphBlend = smoothStep(0.18, 0.82, rawBlend)
            let formA = allForms[idxA]
            let formB = allForms[idxB]
            let activeTitle = morphBlend < 0.5 ? formA.title : formB.title

            // Subtle progressive evolution: layers & harmonics deepen gently over cycles
            let evolution = min(1.0, Double(cycleCount) * 0.12)

            ZStack {
                // Full-bleed unconfined 3D particle canvas + volumetric misty nebula layers
                Canvas { context, size in
                    let w = size.width
                    let h = size.height
                    let center = CGPoint(x: w * 0.5, y: h * 0.47)
                    let baseScale = min(w, h) * 0.42

                    // 1. MULTI-LAYER GLOWING MISTYNESS (soft breathing nebula clouds behind particles)
                    let mistExpand = 0.72 + (1.0 - fill) * 0.95
                    for m in 0..<4 {
                        let mf = Double(m)
                        let driftX = sin(t * (0.18 + mf * 0.05) + mf * 1.9) * 34.0
                        let driftY = cos(t * (0.15 + mf * 0.04) + mf * 2.4) * 26.0
                        let r = baseScale * (0.65 + mf * 0.28) * mistExpand
                        let mistCenter = CGPoint(x: center.x + driftX, y: center.y + driftY)
                        let mistCol = m.isMultiple(of: 2) ? phaseColor : world.secondaryGlow
                        let alpha = (0.10 + fill * 0.16) * (1.0 - mf * 0.18)

                        context.fill(
                            Path(ellipseIn: CGRect(x: mistCenter.x - r, y: mistCenter.y - r, width: r * 2, height: r * 2)),
                            with: .radialGradient(
                                Gradient(colors: [mistCol.opacity(alpha), mistCol.opacity(alpha * 0.35), .clear]),
                                center: mistCenter,
                                startRadius: 4,
                                endRadius: r
                            )
                        )
                    }

                    // 2. EXAGGERATED IN/OUT BREATH EXPANSION (unconfined — radiates across ENTIRE screen!)
                    // Inhale (fill -> 1): draws all 680+ stars tightly inward into radiant dense geometry (0.38x)
                    // Exhale (fill -> 0): expands dramatically past screen edges (1.55x)
                    let breathRadiusFactor = 1.56 - fill * 1.14
                    let rotY = t * (0.16 + evolution * 0.08)
                    let rotX = 0.34 + sin(t * 0.21) * 0.26
                    let rotZ = sin(t * 0.13) * 0.14

                    let cosY = cos(rotY), sinY = sin(rotY)
                    let cosX = cos(rotX), sinX = sin(rotX)
                    let cosZ = cos(rotZ), sinZ = sin(rotZ)

                    // 3. Multi-layer 680-point morphing sacred geometry!
                    for i in 0..<particleCount {
                        let u = Double(i) / Double(particleCount)
                        let layer = i % 3 // 0 = dense hero geometry, 1 = mid echo, 2 = misty outer aura

                        let pA = samplePoint(form: formA, index: i, count: particleCount, u: u, t: t, evolution: evolution)
                        let pB = samplePoint(form: formB, index: i, count: particleCount, u: u, t: t, evolution: evolution)

                        var x = lerp(pA.x, pB.x, morphBlend)
                        var y = lerp(pA.y, pB.y, morphBlend)
                        var z = lerp(pA.z, pB.z, morphBlend)

                        // Multi-layer depth separation & gentle organic drift
                        let layerScale: Double
                        switch layer {
                        case 0: layerScale = 1.0
                        case 1: layerScale = 1.18 + 0.06 * sin(t * 0.7 + Double(i))
                        default: layerScale = 1.42 + (1.0 - fill) * 0.32
                        }

                        // Subtle twist builds on itself across cycles
                        let twist = (evolution * 0.45) * y
                        let ct = cos(twist), st = sin(twist)
                        let tx = x * ct - z * st
                        let tz = x * st + z * ct
                        x = tx * layerScale * breathRadiusFactor
                        y = y * layerScale * breathRadiusFactor
                        z = tz * layerScale * breathRadiusFactor

                        // 3D rotation (Y -> X -> Z)
                        let x1 = x * cosY + z * sinY
                        let z1 = -x * sinY + z * cosY
                        let y2 = y * cosX - z1 * sinX
                        let z2 = y * sinX + z1 * cosX
                        let x3 = x1 * cosZ - y2 * sinZ
                        let y3 = x1 * sinZ + y2 * cosZ

                        // True perspective projection
                        let persp = 1.0 / max(0.35, 2.35 - z2 * 0.52)
                        let sx = center.x + x3 * baseScale * 1.95 * persp
                        let sy = center.y + y3 * baseScale * 1.95 * persp

                        // Cull safely outside viewport
                        guard sx > -24 && sx < w + 24 && sy > -24 && sy < h + 24 else { continue }

                        let depth = max(0.0, min(1.0, (z2 + 1.4) / 2.8))
                        let baseSize: Double
                        let baseAlpha: Double
                        switch layer {
                        case 0:
                            baseSize = 1.8 + depth * 3.4
                            baseAlpha = 0.42 + depth * 0.54
                        case 1:
                            baseSize = 1.3 + depth * 2.4
                            baseAlpha = 0.24 + depth * 0.38
                        default:
                            // Soft glowing misty stardust halos on outer layer
                            baseSize = 3.2 + depth * 6.5
                            baseAlpha = 0.06 + depth * 0.14
                        }

                        let sizeFinal = baseSize * (0.82 + fill * 0.55)
                        let alphaFinal = baseAlpha * (0.62 + fill * 0.38)
                        let color: Color = (i.isMultiple(of: 5)) ? .white : (layer == 2 ? world.secondaryGlow : phaseColor)
                        let rect = CGRect(x: sx - sizeFinal * 0.5, y: sy - sizeFinal * 0.5, width: sizeFinal, height: sizeFinal)
                        context.fill(Path(ellipseIn: rect), with: .color(color.opacity(min(1.0, alphaFinal))))
                    }

                    // 4. Radiant inner singularity core (flares brightly as you draw the world inward!)
                    let coreR = 22.0 + fill * 54.0
                    context.fill(
                        Path(ellipseIn: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2)),
                        with: .radialGradient(
                            Gradient(colors: [
                                Color.white.opacity(0.18 + fill * 0.42),
                                phaseColor.opacity(0.14 + fill * 0.24),
                                .clear
                            ]),
                            center: center,
                            startRadius: 2,
                            endRadius: coreR
                        )
                    )
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)

                // Clean, minimal floating phase readout & thin luminous breath line (no constraining circle!)
                VStack(spacing: 8) {
                    Spacer()

                    Text(phaseLabel)
                        .font(BrinthTheme.serif(isRunning ? 36 : 30, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                        .shadow(color: .black.opacity(0.42), radius: 14, y: 2)
                        .contentTransition(.opacity)
                        .animation(.easeInOut(duration: 0.45), value: phaseLabel)

                    HStack(spacing: 8) {
                        Text(subtitle)
                            .font(BrinthTheme.sans(12, weight: .semibold))
                            .tracking(1.6)
                            .textCase(.uppercase)
                            .foregroundStyle(isRunning ? phaseColor : BrinthTheme.inkSecondary)

                        Text("·")
                            .foregroundStyle(BrinthTheme.inkTertiary)

                        Text(activeTitle)
                            .font(BrinthTheme.sans(11, weight: .medium))
                            .tracking(1.1)
                            .textCase(.uppercase)
                            .foregroundStyle(BrinthTheme.inkSecondary)
                    }

                    if isRunning {
                        // Sleek glowing horizontal breath progress bar
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.18))
                                .frame(width: 148, height: 3.5)

                            Capsule()
                                .fill(phaseColor)
                                .frame(width: max(6, 148 * CGFloat(phaseProgress)), height: 3.5)
                                .shadow(color: phaseColor.opacity(0.85), radius: 6)
                        }
                        .padding(.top, 2)
                    }

                    Spacer()
                        .frame(height: isRunning ? 102 : 246)
                }
                .allowsHitTesting(false)
            }
        }
    }

    // MARK: - 24 Distinct 3D Sacred Geometric Point-Cloud Generators
    private func samplePoint(
        form: SacredGeometryForm,
        index i: Int,
        count n: Int,
        u: Double,
        t: TimeInterval,
        evolution: Double
    ) -> Vec3 {
        let golden = 2.399963229728653
        let angle = u * 2.0 * .pi
        let di = Double(i)

        switch form {
        case .seedSphere:
            let y = 1.0 - 2.0 * u
            let r = sqrt(max(0.0, 1.0 - y * y))
            let th = di * golden
            return Vec3(x: cos(th) * r, y: y, z: sin(th) * r)

        case .torusVortex:
            let a = di * golden * 0.5
            let b = u * 16.0 * .pi
            let R = 0.78
            let r = 0.34 + 0.08 * evolution
            return Vec3(
                x: (R + r * cos(b)) * cos(a),
                y: r * sin(b),
                z: (R + r * cos(b)) * sin(a)
            )

        case .flowerOfLife:
            let ringIdx = i % 7
            let p = (di / 7.0) * 0.65
            let cx = ringIdx == 0 ? 0.0 : cos(Double(ringIdx - 1) * .pi / 3.0) * 0.48
            let cy = ringIdx == 0 ? 0.0 : sin(Double(ringIdx - 1) * .pi / 3.0) * 0.48
            return Vec3(
                x: cx + cos(p) * 0.48,
                y: cy + sin(p) * 0.48,
                z: sin(p * 2.0 + Double(ringIdx)) * 0.22
            )

        case .doubleHelix:
            let strand = i.isMultiple(of: 2) ? 0.0 : .pi
            let h = u * 2.1 - 1.05
            let th = u * 6.0 * .pi + strand
            let r = 0.52 + 0.14 * sin(Double(i) * 0.3)
            return Vec3(x: cos(th) * r, y: h, z: sin(th) * r)

        case .lotusMandala:
            let petals = 6.0 + floor(evolution * 2.0)
            let ring = Double((i % 4) + 1) / 4.0
            let r = ring * (0.62 + 0.46 * abs(cos(angle * petals * 0.5)))
            return Vec3(x: cos(angle) * r, y: sin(angle) * r, z: (ring - 0.5) * 0.48)

        case .metatronRing:
            let ring = Double(i % 12) / 12.0 * 2.0 * .pi
            let rad = 0.24 + (Double(i / 12) / Double(n / 12)) * 0.88
            return Vec3(x: cos(ring) * rad, y: sin(ring) * rad, z: cos(rad * 6.0) * 0.28)

        case .starTetrahedron:
            let sign = i.isMultiple(of: 2) ? 1.0 : -1.0
            let face = i % 4
            let a = (di * 0.17).truncatingRemainder(dividingBy: 1.0)
            let b = (di * 0.31).truncatingRemainder(dividingBy: 1.0)
            let s1 = 1.0 - sqrt(a)
            let s2 = sqrt(a) * (1.0 - b)
            let s3 = sqrt(a) * b
            let verts = [
                Vec3(x: 1, y: sign, z: 1),
                Vec3(x: -1, y: sign, z: -1),
                Vec3(x: -1, y: -sign, z: 1),
                Vec3(x: 1, y: -sign, z: -1)
            ]
            let v0 = verts[face], v1 = verts[(face + 1) % 4], v2 = verts[(face + 2) % 4]
            let sc = 0.62
            return Vec3(
                x: (v0.x * s1 + v1.x * s2 + v2.x * s3) * sc,
                y: (v0.y * s1 + v1.y * s2 + v2.y * s3) * sc,
                z: (v0.z * s1 + v1.z * s2 + v2.z * s3) * sc
            )

        case .galaxySpiral:
            let arm = Double(i % 4) * (.pi * 0.5)
            let rad = pow(u, 0.72) * 1.15
            let th = arm + rad * 3.4 + sin(di) * 0.14
            return Vec3(x: cos(th) * rad, y: sin(th) * 0.12 * (1.0 - rad) + cos(di * 0.5) * 0.08, z: sin(th) * rad)

        case .lissajousOrb:
            let p = u * 12.0 * .pi
            return Vec3(x: sin(3.0 * p) * 0.88, y: sin(4.0 * p + 1.2) * 0.88, z: sin(5.0 * p + 0.6) * 0.72)

        case .sacredPyramid:
            let level = pow(u, 0.6)
            let edge = Double(i % 4)
            let sidePos = (di * 0.37).truncatingRemainder(dividingBy: 1.0) * 2.0 - 1.0
            let r = level * 0.92
            let px: Double, pz: Double
            if edge == 0 { px = sidePos * r; pz = -r }
            else if edge == 1 { px = r; pz = sidePos * r }
            else if edge == 2 { px = sidePos * r; pz = r }
            else { px = -r; pz = sidePos * r }
            return Vec3(x: px, y: level * 1.4 - 0.7, z: pz)

        case .roseCurve5:
            let k = 5.0
            let r = (0.35 + 0.75 * abs(sin(k * angle))) * (0.75 + 0.25 * Double(i % 2))
            return Vec3(x: cos(angle) * r, y: sin(angle) * r, z: sin(k * angle * 2.0) * 0.28)

        case .rippleWaves:
            let rad = sqrt(u) * 1.12
            let th = di * golden
            return Vec3(x: cos(th) * rad, y: sin(rad * 10.0 - t * 2.0) * 0.24, z: sin(th) * rad)

        case .trefoilKnot:
            let p = u * 2.0 * .pi * 2.0
            let x = (sin(p) + 2.0 * sin(2.0 * p)) * 0.34
            let y = (cos(p) - 2.0 * cos(2.0 * p)) * 0.34
            let z = (-sin(3.0 * p)) * 0.42
            return Vec3(x: x, y: y, z: z)

        case .mobiusRibbon:
            let a = u * 2.0 * .pi * 3.0
            let w = (Double(i % 9) / 8.0 - 0.5) * 0.62
            let R = 0.78
            return Vec3(
                x: (R + w * cos(a * 0.5)) * cos(a),
                y: w * sin(a * 0.5) * 1.3,
                z: (R + w * cos(a * 0.5)) * sin(a)
            )

        case .hexLattice:
            let cols = 26
            let row = Double(i / cols) - 13.0
            let col = Double(i % cols) - 13.0
            let offset = (i / cols).isMultiple(of: 2) ? 0.0 : 0.5
            let x = (col + offset) * 0.085
            let z = row * 0.075
            let y = sin(sqrt(x * x + z * z) * 5.0 - t) * 0.16
            return Vec3(x: x, y: y, z: z)

        case .sunburstRays:
            let ray = Double(i % 16) / 16.0 * 2.0 * .pi
            let r = 0.18 + (Double(i / 16) / Double(n / 16)) * 0.96
            return Vec3(x: cos(ray) * r, y: sin(ray) * r, z: sin(ray * 4.0) * 0.25 * r)

        case .hourglassVortex:
            let y = u * 1.9 - 0.95
            let r = 0.24 + abs(y) * 0.82
            let th = di * golden * 0.4 + y * 3.0
            return Vec3(x: cos(th) * r, y: y, z: sin(th) * r)

        case .petalVortex:
            let petals = 8.0
            let rad = pow(u, 0.78) * 1.1
            let th = angle * 3.0 + rad * 2.4
            let mod = 0.70 + 0.30 * cos(th * petals)
            return Vec3(x: cos(th) * rad * mod, y: sin(th) * rad * mod, z: (u - 0.5) * 0.6)

        case .atomicShells:
            let shell = i % 3
            let a = u * 6.0 * .pi
            let r = 0.86
            let x0 = cos(a) * r
            let y0 = sin(a) * r * 0.42
            let tilt = Double(shell) * (.pi / 3.0)
            return Vec3(x: x0 * cos(tilt) - y0 * sin(tilt), y: x0 * sin(tilt) + y0 * cos(tilt), z: sin(a) * r * 0.72)

        case .octahedron:
            let sx = i.isMultiple(of: 2) ? 1.0 : -1.0
            let sy = (i / 2).isMultiple(of: 2) ? 1.0 : -1.0
            let sz = (i / 4).isMultiple(of: 2) ? 1.0 : -1.0
            let a = (di * 0.19).truncatingRemainder(dividingBy: 1.0)
            let b = (di * 0.37).truncatingRemainder(dividingBy: 1.0)
            let c = (di * 0.53).truncatingRemainder(dividingBy: 1.0)
            let sum = max(0.001, a + b + c)
            return Vec3(x: (a / sum) * sx * 0.96, y: (b / sum) * sy * 0.96, z: (c / sum) * sz * 0.96)

        case .cinquefoilKnot:
            let p = u * 2.0 * .pi * 2.0
            let r = (2.0 + cos(2.5 * p)) * 0.32
            return Vec3(x: r * cos(p), y: sin(2.5 * p) * 0.36, z: r * sin(p))

        case .crownWave:
            let th = angle * 2.0
            let r = 0.82 + 0.18 * cos(th * 6.0)
            return Vec3(x: cos(th) * r, y: sin(th * 6.0) * 0.34, z: sin(th) * r)

        case .supernovaShell:
            let shell = Double((i % 3) + 1) / 3.0
            let y = 1.0 - 2.0 * u
            let r = sqrt(max(0.0, 1.0 - y * y)) * (0.35 + shell * 0.75)
            let th = di * golden
            return Vec3(x: cos(th) * r, y: y * (0.35 + shell * 0.75), z: sin(th) * r)

        case .infinityGate:
            let p = u * 2.0 * .pi * 2.0
            let denom = 1.0 + sin(p) * sin(p)
            let x = (cos(p) / denom) * 1.15
            let y = (sin(p) * cos(p) / denom) * 0.88
            let z = sin(p * 2.0) * 0.35 + (Double(i % 5) - 2.0) * 0.08
            return Vec3(x: x, y: y, z: z)
        }
    }

    private func computeFillAmount(t: TimeInterval) -> Double {
        guard isRunning else {
            return 0.48 + 0.30 * sin(t * 0.55)
        }
        return Double(max(0.0, min(1.0, (breathScale - 0.62) / 0.42)))
    }

    private func currentPhaseColor() -> Color {
        guard isRunning else { return world.accentColor }
        switch phase {
        case .inhale, .topUp:
            return world.accentColor
        case .hold, .rest:
            return Color(red: 0.99, green: 0.88, blue: 0.66)
        case .exhale:
            return Color(red: 0.72, green: 0.84, blue: 0.99)
        }
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * t
    }

    private func smoothStep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
        let v = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
        return v * v * (3.0 - 2.0 * v)
    }
}
