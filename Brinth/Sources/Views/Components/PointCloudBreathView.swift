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

    // Non-linear order so consecutive forms feel wonderfully varied and never repetitive
    static let evolutionOrder: [SacredGeometryForm] = [
        .seedSphere, .lotusMandala, .doubleHelix, .torusVortex,
        .galaxySpiral, .flowerOfLife, .infinityGate, .rippleWaves,
        .starTetrahedron, .roseCurve5, .mobiusRibbon, .sunburstRays,
        .trefoilKnot, .hourglassVortex, .metatronRing, .atomicShells,
        .petalVortex, .crownWave, .lissajousOrb, .octahedron,
        .cinquefoilKnot, .sacredPyramid, .hexLattice, .supernovaShell
    ]
}

private struct Vec3 {
    var x: Double
    var y: Double
    var z: Double
}

/// Full-bleed, silky-smooth, zero-jump 3D morphing sacred geometry field.
/// Inhale = expands & blooms BIGGER. Exhale = contracts calmly SMALLER.
struct PointCloudCanvasView: View {
    let breathScale: CGFloat          // ~0.62 (empty/exhaled) ... ~1.06 (full/inhaled)
    let phase: BreathPhaseKind
    let isRunning: Bool
    let sessionElapsed: Double        // strictly monotonic -> ZERO jumps!
    let world: SanctuaryWorld
    let activeFormName: Binding<String>?

    private let particleCount = 680

    init(
        breathScale: CGFloat,
        phase: BreathPhaseKind,
        isRunning: Bool,
        sessionElapsed: Double,
        world: SanctuaryWorld,
        activeFormName: Binding<String>? = nil
    ) {
        self.breathScale = breathScale
        self.phase = phase
        self.isRunning = isRunning
        self.sessionElapsed = sessionElapsed
        self.world = world
        self.activeFormName = activeFormName
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let fill = computeFillAmount(t: t)

            // STRICTLY MONOTONIC continuous morph progress — zero jumps ever!
            // Each sacred form glides gently over ~14 seconds, then blends continuously into the next.
            let continuousClock = isRunning ? (sessionElapsed / 14.0) : (t / 16.0)
            let order = SacredGeometryForm.evolutionOrder
            let count = order.count
            let rawIndex = Int(floor(continuousClock))
            let epoch = rawIndex / count // increments every full 24-form cycle -> endless harmonic evolution!
            let idxA = ((rawIndex % count) + count) % count
            let idxB = (idxA + 1) % count
            let frac = continuousClock - floor(continuousClock)
            let morphBlend = smoothStep(0.15, 0.85, frac)

            let formA = order[idxA]
            let formB = order[idxB]
            let evolution = Double(epoch) * 0.35 + (continuousClock * 0.025)

            // Ultra-smooth continuous palette blending (no harsh snapping between phases!)
            let phaseColor = smoothBlendedColor(fill: fill, t: t)

            Canvas { context, size in
                let w = size.width
                let h = size.height
                let center = CGPoint(x: w * 0.5, y: h * 0.43)
                let baseScale = min(w, h) * 0.40

                // 1. MULTI-LAYER GLOWING MISTYNESS — grows gently bigger as you inhale!
                let mistExpand = 0.65 + fill * 0.90
                for m in 0..<4 {
                    let mf = Double(m)
                    let driftX = sin(t * (0.16 + mf * 0.04) + mf * 1.9) * 32.0
                    let driftY = cos(t * (0.13 + mf * 0.04) + mf * 2.3) * 24.0
                    let r = baseScale * (0.58 + mf * 0.28) * mistExpand
                    let mc = CGPoint(x: center.x + driftX, y: center.y + driftY)
                    let col = m.isMultiple(of: 2) ? phaseColor : world.secondaryGlow
                    let alpha = (0.09 + fill * 0.14) * (1.0 - mf * 0.18)

                    context.fill(
                        Path(ellipseIn: CGRect(x: mc.x - r, y: mc.y - r, width: r * 2, height: r * 2)),
                        with: .radialGradient(
                            Gradient(colors: [col.opacity(alpha), col.opacity(alpha * 0.35), .clear]),
                            center: mc,
                            startRadius: 4,
                            endRadius: r
                        )
                    )
                }

                // 2. INHALE = BIGGER (1.48x), EXHALE = SMALLER (0.46x)
                let breathRadiusFactor = 0.46 + fill * 1.02
                let rotY = t * 0.15
                let rotX = 0.32 + sin(t * 0.19) * 0.24
                let rotZ = sin(t * 0.11) * 0.12

                let cosY = cos(rotY), sinY = sin(rotY)
                let cosX = cos(rotX), sinX = sin(rotX)
                let cosZ = cos(rotZ), sinZ = sin(rotZ)

                // 3. 680-point continuously morphing multi-layer sacred geometry
                for i in 0..<particleCount {
                    let u = Double(i) / Double(particleCount)
                    let layer = i % 3

                    let pA = samplePoint(form: formA, index: i, count: particleCount, u: u, t: t, evolution: evolution)
                    let pB = samplePoint(form: formB, index: i, count: particleCount, u: u, t: t, evolution: evolution)

                    var x = lerp(pA.x, pB.x, morphBlend)
                    var y = lerp(pA.y, pB.y, morphBlend)
                    var z = lerp(pA.z, pB.z, morphBlend)

                    let layerScale: Double
                    switch layer {
                    case 0: layerScale = 1.0
                    case 1: layerScale = 1.18 + 0.05 * sin(t * 0.65 + Double(i))
                    default: layerScale = 1.38 + fill * 0.24
                    }

                    // Gentle continuous harmonic twist evolving over time (keeps forms fresh forever!)
                    let twist = sin(evolution * 0.6 + t * 0.06) * 0.55 * y
                    let ct = cos(twist), st = sin(twist)
                    let tx = x * ct - z * st
                    let tz = x * st + z * ct
                    x = tx * layerScale * breathRadiusFactor
                    y = y * layerScale * breathRadiusFactor
                    z = tz * layerScale * breathRadiusFactor

                    // Smooth 3D rotation
                    let x1 = x * cosY + z * sinY
                    let z1 = -x * sinY + z * cosY
                    let y2 = y * cosX - z1 * sinX
                    let z2 = y * sinX + z1 * cosX
                    let x3 = x1 * cosZ - y2 * sinZ
                    let y3 = x1 * sinZ + y2 * cosZ

                    let persp = 1.0 / max(0.38, 2.38 - z2 * 0.52)
                    let sx = center.x + x3 * baseScale * 1.92 * persp
                    let sy = center.y + y3 * baseScale * 1.92 * persp

                    guard sx > -24 && sx < w + 24 && sy > -24 && sy < h + 24 else { continue }

                    let depth = max(0.0, min(1.0, (z2 + 1.4) / 2.8))
                    let baseSize: Double
                    let baseAlpha: Double
                    switch layer {
                    case 0:
                        baseSize = 1.9 + depth * 3.3
                        baseAlpha = 0.44 + depth * 0.52
                    case 1:
                        baseSize = 1.4 + depth * 2.4
                        baseAlpha = 0.24 + depth * 0.36
                    default:
                        baseSize = 3.6 + depth * 6.8
                        baseAlpha = 0.06 + depth * 0.14
                    }

                    let sizeFinal = baseSize * (0.78 + fill * 0.56)
                    let alphaFinal = baseAlpha * (0.58 + fill * 0.42)
                    let color: Color = i.isMultiple(of: 5) ? .white : (layer == 2 ? world.secondaryGlow : phaseColor)
                    context.fill(
                        Path(ellipseIn: CGRect(x: sx - sizeFinal * 0.5, y: sy - sizeFinal * 0.5, width: sizeFinal, height: sizeFinal)),
                        with: .color(color.opacity(min(1.0, alphaFinal)))
                    )
                }

                // 4. Radiant inner glow core — expands softly on inhale!
                let coreR = 18.0 + fill * 52.0
                context.fill(
                    Path(ellipseIn: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color.white.opacity(0.16 + fill * 0.34),
                            phaseColor.opacity(0.12 + fill * 0.22),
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
            .onChange(of: morphBlend < 0.5 ? formA.title : formB.title) { _, newTitle in
                activeFormName?.wrappedValue = newTitle
            }
        }
    }

    // Continuous smooth color interpolation driven by fill + slow ambient hue drift (zero sharp snaps!)
    private func smoothBlendedColor(fill: Double, t: TimeInterval) -> Color {
        let breathGlow = 0.5 + 0.5 * sin(t * 0.22)
        let warm = Color(red: 0.99, green: 0.89, blue: 0.68)
        let cool = Color(red: 0.72, green: 0.85, blue: 0.99)
        // Subtle interpolation instead of hard switch
        let mixRatio = max(0.0, min(1.0, fill * 0.70 + breathGlow * 0.30))
        if mixRatio < 0.5 {
            return world.accentColor.opacity(0.95)
        } else {
            return mixRatio > 0.78 ? warm.opacity(0.95) : cool.opacity(0.95)
        }
    }

    // True continuous fill amount: 0 = small/exhaled, 1 = big/inhaled
    private func computeFillAmount(t: TimeInterval) -> Double {
        guard isRunning else {
            return 0.50 + 0.36 * sin(t * 0.52)
        }
        return Double(max(0.0, min(1.0, (breathScale - 0.62) / 0.42)))
    }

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
            let r = 0.34 + 0.06 * sin(evolution)
            return Vec3(x: (R + r * cos(b)) * cos(a), y: r * sin(b), z: (R + r * cos(b)) * sin(a))

        case .flowerOfLife:
            let ringIdx = i % 7
            let p = (di / 7.0) * 0.65
            let cx = ringIdx == 0 ? 0.0 : cos(Double(ringIdx - 1) * .pi / 3.0) * 0.48
            let cy = ringIdx == 0 ? 0.0 : sin(Double(ringIdx - 1) * .pi / 3.0) * 0.48
            return Vec3(x: cx + cos(p) * 0.48, y: cy + sin(p) * 0.48, z: sin(p * 2.0 + Double(ringIdx)) * 0.22)

        case .doubleHelix:
            let strand = i.isMultiple(of: 2) ? 0.0 : .pi
            let h = u * 2.1 - 1.05
            let th = u * 6.0 * .pi + strand + evolution * 0.4
            let r = 0.52 + 0.12 * sin(di * 0.3)
            return Vec3(x: cos(th) * r, y: h, z: sin(th) * r)

        case .lotusMandala:
            let petals = 6.0 + floor(evolution.truncatingRemainder(dividingBy: 3.0))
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
            let s1 = 1.0 - sqrt(a), s2 = sqrt(a) * (1.0 - b), s3 = sqrt(a) * b
            let verts = [Vec3(x: 1, y: sign, z: 1), Vec3(x: -1, y: sign, z: -1), Vec3(x: -1, y: -sign, z: 1), Vec3(x: 1, y: -sign, z: -1)]
            let v0 = verts[face], v1 = verts[(face + 1) % 4], v2 = verts[(face + 2) % 4]
            let sc = 0.62
            return Vec3(x: (v0.x * s1 + v1.x * s2 + v2.x * s3) * sc, y: (v0.y * s1 + v1.y * s2 + v2.y * s3) * sc, z: (v0.z * s1 + v1.z * s2 + v2.z * s3) * sc)

        case .galaxySpiral:
            let arm = Double(i % 4) * (.pi * 0.5)
            let rad = pow(u, 0.72) * 1.15
            let th = arm + rad * (3.2 + 0.5 * sin(evolution)) + sin(di) * 0.14
            return Vec3(x: cos(th) * rad, y: sin(th) * 0.12 * (1.0 - rad) + cos(di * 0.5) * 0.08, z: sin(th) * rad)

        case .lissajousOrb:
            let p = u * 12.0 * .pi
            return Vec3(x: sin(3.0 * p) * 0.88, y: sin(4.0 * p + 1.2) * 0.88, z: sin(5.0 * p + 0.6 + evolution * 0.2) * 0.72)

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
            return Vec3(x: cos(th) * rad, y: sin(rad * 10.0 - t * 1.4) * 0.24, z: sin(th) * rad)

        case .trefoilKnot:
            let p = u * 2.0 * .pi * 2.0
            return Vec3(x: (sin(p) + 2.0 * sin(2.0 * p)) * 0.34, y: (cos(p) - 2.0 * cos(2.0 * p)) * 0.34, z: (-sin(3.0 * p)) * 0.42)

        case .mobiusRibbon:
            let a = u * 2.0 * .pi * 3.0
            let w = (Double(i % 9) / 8.0 - 0.5) * 0.62
            let R = 0.78
            return Vec3(x: (R + w * cos(a * 0.5)) * cos(a), y: w * sin(a * 0.5) * 1.3, z: (R + w * cos(a * 0.5)) * sin(a))

        case .hexLattice:
            let cols = 26
            let row = Double(i / cols) - 13.0
            let col = Double(i % cols) - 13.0
            let offset = (i / cols).isMultiple(of: 2) ? 0.0 : 0.5
            let x = (col + offset) * 0.085
            let z = row * 0.075
            let y = sin(sqrt(x * x + z * z) * 5.0 - t * 0.8) * 0.16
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
            return Vec3(x: (cos(p) / denom) * 1.15, y: (sin(p) * cos(p) / denom) * 0.88, z: sin(p * 2.0) * 0.35 + (Double(i % 5) - 2.0) * 0.08)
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
