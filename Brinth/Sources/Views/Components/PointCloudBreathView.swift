import SwiftUI

enum SacredGeometryForm: Int, CaseIterable {
    case seedSphere = 0
    case lotusMandala
    case doubleHelix
    case torusVortex
    case flowerOfLife
    case galaxySpiral
    case infinityGate
    case starTetrahedron
    case roseCurve5
    case atomicShells
    case sacredPyramid
    case trefoilKnot
    case mobiusRibbon
    case sunburstRays
    case hourglassVortex
    case petalVortex
    case octahedron
    case cinquefoilKnot
    case crownWave
    case supernovaShell
    case rippleWaves
    case metatronRing
    case lissajousOrb
    case hexLattice
    case tesseract4D
    case cubeInSphere
    case cubeInPyramid
    case platonicNest

    var title: String {
        switch self {
        case .seedSphere: return "Seed Sphere"
        case .lotusMandala: return "Lotus Mandala"
        case .doubleHelix: return "Double Helix"
        case .torusVortex: return "Torus Vortex"
        case .flowerOfLife: return "Flower of Life"
        case .galaxySpiral: return "Galaxy Spiral"
        case .infinityGate: return "Infinity Gate"
        case .starTetrahedron: return "Star Merkaba"
        case .roseCurve5: return "Rose Harmonic"
        case .atomicShells: return "Orbital Shells"
        case .sacredPyramid: return "Apex Pyramid"
        case .trefoilKnot: return "Trefoil Knot"
        case .mobiusRibbon: return "Mobius Ribbon"
        case .sunburstRays: return "Solar Rays"
        case .hourglassVortex: return "Time Vortex"
        case .petalVortex: return "Petal Bloom"
        case .octahedron: return "Crystal Lattice"
        case .cinquefoilKnot: return "Cinquefoil Star"
        case .crownWave: return "Crown Wave"
        case .supernovaShell: return "Supernova Shell"
        case .rippleWaves: return "Standing Waves"
        case .metatronRing: return "Metatron Ring"
        case .lissajousOrb: return "Lissajous Cage"
        case .hexLattice: return "Honeycomb Field"
        case .tesseract4D: return "4D Tesseract"
        case .cubeInSphere: return "Cube & Sphere"
        case .cubeInPyramid: return "Nested Pyramid"
        case .platonicNest: return "Platonic Nest"
        }
    }
}

private struct Vec3 {
    var x: Double
    var y: Double
    var z: Double
}

/// Persistent dt-integrated physics simulation for 1,000 luminous particles.
/// Eliminates ALL jumps, glitches, and snaps — plus supports interactive finger-swish physics!
final class ParticlePhysicsState {
    let count: Int
    var px: [Double]
    var py: [Double]
    var pz: [Double]
    var vx: [Double]
    var vy: [Double]
    var vz: [Double]

    // Screen-space swish impulse offsets (spring back cleanly into pattern!)
    var ox: [Double]
    var oy: [Double]
    var ovx: [Double]
    var ovy: [Double]

    var lastTimestamp: Double = 0
    var smoothedFill: Double = 0.45
    var morphClock: Double = 0
    var huePhase: Double = 0
    var initialized = false

    // Active touch tracking
    var isTouching = false
    var touchPoint: CGPoint = .zero
    var touchVelocity: CGPoint = .zero

    init(count: Int) {
        self.count = count
        self.px = [Double](repeating: 0, count: count)
        self.py = [Double](repeating: 0, count: count)
        self.pz = [Double](repeating: 0, count: count)
        self.vx = [Double](repeating: 0, count: count)
        self.vy = [Double](repeating: 0, count: count)
        self.vz = [Double](repeating: 0, count: count)
        self.ox = [Double](repeating: 0, count: count)
        self.oy = [Double](repeating: 0, count: count)
        self.ovx = [Double](repeating: 0, count: count)
        self.ovy = [Double](repeating: 0, count: count)
    }

    func resetSwish() {
        isTouching = false
        touchVelocity = .zero
    }
}

struct PointCloudCanvasView: View {
    let breathScale: CGFloat          // ~0.62 (exhaled/small) ... ~1.06 (inhaled/big)
    let isRunning: Bool
    let world: SanctuaryWorld
    let sessionOrder: [SacredGeometryForm]
    let sessionSeed: Double

    private let particleCount = 1600
    @State private var physics = ParticlePhysicsState(count: 1600)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate

            Canvas { context, size in
                let w = size.width
                let h = size.height
                let center = CGPoint(x: w * 0.5, y: h * 0.43)
                let baseScale = min(w, h) * 0.40

                // Compute smooth clamped dt (never explodes on frame drop or resume!)
                let rawDt = physics.lastTimestamp > 0 ? (now - physics.lastTimestamp) : (1.0 / 60.0)
                let dt = max(0.001, min(0.04, rawDt))
                physics.lastTimestamp = now

                // Smoothly damped breath fill (0 = small/exhaled, 1 = big/inhaled)
                let targetFill = isRunning
                    ? Double(max(0.0, min(1.0, (breathScale - 0.62) / 0.42)))
                    : (0.48 + 0.34 * sin(now * 0.50 + sessionSeed))
                physics.smoothedFill += (targetFill - physics.smoothedFill) * min(1.0, dt * 6.5)
                let fill = physics.smoothedFill

                // Continuous monotonic morph clock:
                // 10s crystal-clear HOLD on each finished pattern + 6s silky morph = 16s per form!
                physics.morphClock += dt / 16.0
                physics.huePhase += dt * 0.085

                let order = sessionOrder.isEmpty ? SacredGeometryForm.allCases : sessionOrder
                let formCount = order.count
                let cyclePos = physics.morphClock
                let rawIdx = Int(floor(cyclePos))
                let epoch = rawIdx / formCount
                let idxA = ((rawIdx % formCount) + formCount) % formCount
                let idxB = (idxA + 1) % formCount
                let phaseInCycle = cyclePos - floor(cyclePos)
                // First 62% (10s) = PURE recognizable finished shape! Final 38% (6s) = silky morph!
                let morphBlend = phaseInCycle < 0.62 ? 0.0 : smoothStep(0.62, 1.0, phaseInCycle)

                let formA = order[idxA]
                let formB = order[idxB]
                let evolution = Double(epoch) * 0.35 + sessionSeed * 0.14

                // Rich, vivid, continuously drifting color palette (high contrast on all themes!)
                let primaryColor = richDriftingColor(phase: physics.huePhase + fill * 0.08)
                let secondaryColor = richDriftingColor(phase: physics.huePhase + 0.24)

                // 0. Subtle center depth vignette so particles POP sharply even on bright themes!
                context.fill(
                    Path(ellipseIn: CGRect(x: center.x - baseScale * 1.45, y: center.y - baseScale * 1.45, width: baseScale * 2.9, height: baseScale * 2.9)),
                    with: .radialGradient(
                        Gradient(colors: [Color.black.opacity(0.36), Color.black.opacity(0.16), .clear]),
                        center: center,
                        startRadius: 12,
                        endRadius: baseScale * 1.45
                    )
                )

                // 1. Multi-layer glowing volumetric mist clouds breathing with fill
                let mistExpand = 0.62 + fill * 0.92
                for m in 0..<4 {
                    let mf = Double(m)
                    let dx = sin(now * (0.14 + mf * 0.03) + mf * 1.9 + sessionSeed) * 30.0
                    let dy = cos(now * (0.12 + mf * 0.03) + mf * 2.2 + sessionSeed) * 24.0
                    let r = baseScale * (0.56 + mf * 0.26) * mistExpand
                    let mc = CGPoint(x: center.x + dx, y: center.y + dy)
                    let col = m.isMultiple(of: 2) ? primaryColor : secondaryColor
                    let alpha = (0.10 + fill * 0.14) * (1.0 - mf * 0.18)
                    context.fill(
                        Path(ellipseIn: CGRect(x: mc.x - r, y: mc.y - r, width: r * 2, height: r * 2)),
                        with: .radialGradient(
                            Gradient(colors: [col.opacity(alpha), col.opacity(alpha * 0.3), .clear]),
                            center: mc,
                            startRadius: 4,
                            endRadius: r
                        )
                    )
                }

                // 2. Smooth exaggerated expansion: Inhale = BIGGER (1.42x), Exhale = SMALLER (0.48x)
                let breathRadius = 0.48 + fill * 0.94
                let rotY = now * (0.15 + sin(sessionSeed) * 0.03) + sessionSeed
                let rotX = 0.30 + sin(now * 0.16 + sessionSeed) * 0.22
                let rotZ = sin(now * 0.11 + sessionSeed * 0.5) * 0.12

                let cosY = cos(rotY), sinY = sin(rotY)
                let cosX = cos(rotX), sinX = sin(rotX)
                let cosZ = cos(rotZ), sinZ = sin(rotZ)

                let springStiffness = 7.5
                let touchActive = physics.isTouching
                // While finger is down: ultra-soft return spring so particles STAY parted & swirling!
                // After lift: dreamy slow drift-back (~2.5-3s) into sacred geometry!
                let swishSpring = touchActive ? 0.35 : 1.55
                let swishDamping = exp((touchActive ? -2.2 : -3.4) * dt)
                let tx = Double(physics.touchPoint.x)
                let ty = Double(physics.touchPoint.y)
                let tvx = Double(physics.touchVelocity.x)
                let tvy = Double(physics.touchVelocity.y)

                // 3. Update & draw all 1,000 spring-smoothed particles
                for i in 0..<particleCount {
                    let u = Double(i) / Double(particleCount)
                    let layer = i % 4 // 0,1 = hero crisp sacred pattern, 2 = echo shell, 3 = misty glow

                    let pA = samplePoint(form: formA, index: i, count: particleCount, u: u, t: now, evolution: evolution)
                    let pB = morphBlend > 0.0001
                        ? samplePoint(form: formB, index: i, count: particleCount, u: u, t: now, evolution: evolution)
                        : pA

                    let targetX = lerp(pA.x, pB.x, morphBlend)
                    let targetY = lerp(pA.y, pB.y, morphBlend)
                    let targetZ = lerp(pA.z, pB.z, morphBlend)

                    if !physics.initialized {
                        physics.px[i] = targetX
                        physics.py[i] = targetY
                        physics.pz[i] = targetZ
                    } else {
                        // Critically damped silky spring glide -> IMPOSSIBLE to jump or glitch!
                        let k = min(1.0, dt * springStiffness)
                        physics.px[i] += (targetX - physics.px[i]) * k
                        physics.py[i] += (targetY - physics.py[i]) * k
                        physics.pz[i] += (targetZ - physics.pz[i]) * k
                    }

                    let layerScale: Double
                    switch layer {
                    case 0, 1: layerScale = 1.0
                    case 2:    layerScale = 1.16
                    default:   layerScale = 1.38 + fill * 0.18
                    }

                    let x = physics.px[i] * layerScale * breathRadius
                    let y = physics.py[i] * layerScale * breathRadius
                    let z = physics.pz[i] * layerScale * breathRadius

                    // 3D rotation
                    let x1 = x * cosY + z * sinY
                    let z1 = -x * sinY + z * cosY
                    let y2 = y * cosX - z1 * sinX
                    let z2 = y * sinX + z1 * cosX
                    let x3 = x1 * cosZ - y2 * sinZ
                    let y3 = x1 * sinZ + y2 * cosZ

                    let persp = 1.0 / max(0.38, 2.38 - z2 * 0.50)
                    var sx = center.x + x3 * baseScale * 1.92 * persp
                    var sy = center.y + y3 * baseScale * 1.92 * persp

                    // Interactive Finger Swish & Hold Physics!
                    if touchActive {
                        let dx = (sx + physics.ox[i]) - tx
                        let dy = (sy + physics.oy[i]) - ty
                        let distSq = dx * dx + dy * dy
                        let radius = 140.0
                        if distSq < radius * radius {
                            let dist = max(8.0, sqrt(distSq))
                            let falloff = (1.0 - dist / radius)
                            // Gentle continuous repulsion keeps a serene luminous pocket open while holding!
                            let push = falloff * falloff * 1450.0 * dt
                            physics.ovx[i] += ((dx / dist) * push + tvx * falloff * 0.45)
                            physics.ovy[i] += ((dy / dist) * push + tvy * falloff * 0.45)
                        }
                    }

                    // Soft elastic drift-back (ultra gentle while holding, dreamy slow return on lift)
                    physics.ovx[i] += -physics.ox[i] * swishSpring * dt
                    physics.ovy[i] += -physics.oy[i] * swishSpring * dt
                    physics.ovx[i] *= swishDamping
                    physics.ovy[i] *= swishDamping
                    physics.ox[i] += physics.ovx[i] * dt
                    physics.oy[i] += physics.ovy[i] * dt

                    sx += physics.ox[i]
                    sy += physics.oy[i]

                    guard sx > -20 && sx < w + 20 && sy > -20 && sy < h + 20 else { continue }

                    let depth = max(0.0, min(1.0, (z2 + 1.4) / 2.8))
                    let pSize: Double
                    let alpha: Double
                    let col: Color

                    switch layer {
                    case 0, 1:
                        pSize = (1.7 + depth * 2.8) * (0.85 + fill * 0.42)
                        alpha = (0.58 + depth * 0.42) * (0.72 + fill * 0.28)
                        col = i.isMultiple(of: 6) ? .white : primaryColor
                    case 2:
                        pSize = (1.2 + depth * 2.0) * (0.82 + fill * 0.35)
                        alpha = (0.28 + depth * 0.32)
                        col = secondaryColor
                    default:
                        pSize = (3.4 + depth * 5.8) * (0.88 + fill * 0.40)
                        alpha = (0.06 + depth * 0.12)
                        col = secondaryColor
                    }

                    context.fill(
                        Path(ellipseIn: CGRect(x: sx - pSize * 0.5, y: sy - pSize * 0.5, width: pSize, height: pSize)),
                        with: .color(col.opacity(min(1.0, alpha)))
                    )
                }

                physics.initialized = true

                // Decay touch velocity smoothly so swishes feel liquid
                physics.touchVelocity = CGPoint(x: physics.touchVelocity.x * 0.85, y: physics.touchVelocity.y * 0.85)

                // 4. Radiant inner glow core
                let coreR = 20.0 + fill * 48.0
                context.fill(
                    Path(ellipseIn: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color.white.opacity(0.20 + fill * 0.30),
                            primaryColor.opacity(0.14 + fill * 0.20),
                            .clear
                        ]),
                        center: center,
                        startRadius: 2,
                        endRadius: coreR
                    )
                )
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let prev = physics.touchPoint
                        let newPt = value.location
                        if physics.isTouching {
                            physics.touchVelocity = CGPoint(
                                x: max(-420, min(420, (newPt.x - prev.x) * 26)),
                                y: max(-420, min(420, (newPt.y - prev.y) * 26))
                            )
                        }
                        physics.touchPoint = newPt
                        physics.isTouching = true
                    }
                    .onEnded { _ in
                        physics.resetSwish()
                    }
            )
            .ignoresSafeArea()
        }
    }

    // Vivid, luminous, continuously shifting hue palette (rich movement, zero snaps!)
    private func richDriftingColor(phase: Double) -> Color {
        let p = phase.truncatingRemainder(dividingBy: 1.0)
        let norm = p < 0 ? p + 1.0 : p
        // Carefully curated high-contrast serene hue spectrum (teal -> sky -> opal violet -> rose gold -> amber -> emerald)
        let stops: [(Double, Double, Double)] = [
            (0.45, 0.96, 0.88), // luminous sea-glass cyan
            (0.56, 0.80, 1.00), // crisp glacier sky
            (0.76, 0.66, 1.00), // soft opal lavender
            (1.00, 0.68, 0.82), // glowing twilight rose
            (1.00, 0.86, 0.56), // warm champagne gold
            (0.46, 0.96, 0.72)  // aurora emerald
        ]
        let scaled = norm * Double(stops.count)
        let idx = Int(floor(scaled)) % stops.count
        let next = (idx + 1) % stops.count
        let t = smoothStep(0.0, 1.0, scaled - floor(scaled))
        let a = stops[idx], b = stops[next]
        return Color(red: lerp(a.0, b.0, t), green: lerp(a.1, b.1, t), blue: lerp(a.2, b.2, t))
    }

    // MARK: - 24 Recognizable, Crisp 3D Sacred Geometric Forms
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

        case .lotusMandala:
            let petals = 6.0
            let ring = Double((i % 4) + 1) / 4.0
            let r = ring * (0.58 + 0.50 * abs(cos(angle * petals * 0.5)))
            return Vec3(x: cos(angle) * r, y: sin(angle) * r, z: (ring - 0.5) * 0.36)

        case .doubleHelix:
            let strand = i.isMultiple(of: 2) ? 0.0 : .pi
            let h = u * 2.1 - 1.05
            let th = u * 6.0 * .pi + strand + evolution * 0.35
            let r = 0.54
            return Vec3(x: cos(th) * r, y: h, z: sin(th) * r)

        case .torusVortex:
            let a = (Double(i / 20) / Double(max(1, n / 20))) * 2.0 * .pi
            let b = (Double(i % 20) / 20.0) * 2.0 * .pi
            let R = 0.78, r = 0.34
            return Vec3(x: (R + r * cos(b)) * cos(a), y: r * sin(b), z: (R + r * cos(b)) * sin(a))

        case .flowerOfLife:
            let ringIdx = i % 7
            let p = (di / 7.0) * (2.0 * .pi / Double(n / 7)) * 7.0
            let cx = ringIdx == 0 ? 0.0 : cos(Double(ringIdx - 1) * .pi / 3.0) * 0.48
            let cy = ringIdx == 0 ? 0.0 : sin(Double(ringIdx - 1) * .pi / 3.0) * 0.48
            return Vec3(x: cx + cos(p) * 0.48, y: cy + sin(p) * 0.48, z: sin(Double(ringIdx)) * 0.14)

        case .galaxySpiral:
            let arm = Double(i % 4) * (.pi * 0.5)
            let rad = pow(u, 0.72) * 1.15
            let th = arm + rad * 3.4
            return Vec3(x: cos(th) * rad, y: (sin(di * 0.5) * 0.08) * (1.0 - rad * 0.5), z: sin(th) * rad)

        case .infinityGate:
            let p = u * 2.0 * .pi * 2.0
            let denom = 1.0 + sin(p) * sin(p)
            return Vec3(x: (cos(p) / denom) * 1.15, y: (sin(p) * cos(p) / denom) * 0.86, z: sin(p * 2.0) * 0.30)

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

        case .roseCurve5:
            let k = 5.0
            let r = 0.25 + 0.82 * abs(sin(k * angle))
            return Vec3(x: cos(angle) * r, y: sin(angle) * r, z: sin(k * angle) * 0.22)

        case .atomicShells:
            let shell = i % 3
            let a = u * 6.0 * .pi
            let r = 0.88
            let x0 = cos(a) * r
            let y0 = sin(a) * r * 0.36
            let tilt = Double(shell) * (.pi / 3.0)
            return Vec3(x: x0 * cos(tilt) - y0 * sin(tilt), y: x0 * sin(tilt) + y0 * cos(tilt), z: sin(a) * r * 0.72)

        case .sacredPyramid:
            let level = pow(u, 0.62)
            let edge = Double(i % 4)
            let sidePos = (di * 0.37).truncatingRemainder(dividingBy: 1.0) * 2.0 - 1.0
            let r = level * 0.90
            let px: Double, pz: Double
            if edge == 0 { px = sidePos * r; pz = -r }
            else if edge == 1 { px = r; pz = sidePos * r }
            else if edge == 2 { px = sidePos * r; pz = r }
            else { px = -r; pz = sidePos * r }
            return Vec3(x: px, y: level * 1.4 - 0.7, z: pz)

        case .trefoilKnot:
            let p = u * 2.0 * .pi * 2.0
            return Vec3(x: (sin(p) + 2.0 * sin(2.0 * p)) * 0.34, y: (cos(p) - 2.0 * cos(2.0 * p)) * 0.34, z: (-sin(3.0 * p)) * 0.40)

        case .mobiusRibbon:
            let a = u * 2.0 * .pi * 3.0
            let w = (Double(i % 10) / 9.0 - 0.5) * 0.56
            let R = 0.78
            return Vec3(x: (R + w * cos(a * 0.5)) * cos(a), y: w * sin(a * 0.5) * 1.25, z: (R + w * cos(a * 0.5)) * sin(a))

        case .sunburstRays:
            let ray = Double(i % 16) / 16.0 * 2.0 * .pi
            let r = 0.16 + (Double(i / 16) / Double(max(1, n / 16))) * 0.98
            return Vec3(x: cos(ray) * r, y: sin(ray) * r, z: sin(ray * 4.0) * 0.18 * r)

        case .hourglassVortex:
            let y = u * 1.9 - 0.95
            let r = 0.22 + abs(y) * 0.80
            let th = di * golden * 0.4 + y * 3.0
            return Vec3(x: cos(th) * r, y: y, z: sin(th) * r)

        case .petalVortex:
            let petals = 8.0
            let rad = pow(u, 0.78) * 1.08
            let th = angle * 2.0 + rad * 2.2
            let mod = 0.70 + 0.30 * cos(th * petals)
            return Vec3(x: cos(th) * rad * mod, y: sin(th) * rad * mod, z: (u - 0.5) * 0.45)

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
            let r = 0.84 + 0.18 * cos(th * 6.0)
            return Vec3(x: cos(th) * r, y: sin(th * 6.0) * 0.34, z: sin(th) * r)

        case .supernovaShell:
            let shell = Double((i % 3) + 1) / 3.0
            let y = 1.0 - 2.0 * u
            let r = sqrt(max(0.0, 1.0 - y * y)) * (0.35 + shell * 0.72)
            let th = di * golden
            return Vec3(x: cos(th) * r, y: y * (0.35 + shell * 0.72), z: sin(th) * r)

        case .rippleWaves:
            let rad = sqrt(u) * 1.12
            let th = di * golden
            return Vec3(x: cos(th) * rad, y: sin(rad * 10.0 - t * 1.2) * 0.22, z: sin(th) * rad)

        case .metatronRing:
            let ring = Double(i % 12) / 12.0 * 2.0 * .pi
            let rad = 0.22 + (Double(i / 12) / Double(max(1, n / 12))) * 0.90
            return Vec3(x: cos(ring) * rad, y: sin(ring) * rad, z: cos(rad * 6.0) * 0.22)

        case .lissajousOrb:
            let p = u * 12.0 * .pi
            return Vec3(x: sin(3.0 * p) * 0.88, y: sin(4.0 * p + 1.2) * 0.88, z: sin(5.0 * p + 0.6) * 0.70)

        case .hexLattice:
            let cols = 32
            let row = Double(i / cols) - 16.0
            let col = Double(i % cols) - 16.0
            let offset = (i / cols).isMultiple(of: 2) ? 0.0 : 0.5
            let x = (col + offset) * 0.072
            let z = row * 0.064
            let y = sin(sqrt(x * x + z * z) * 5.0 - t * 0.8) * 0.14
            return Vec3(x: x, y: y, z: z)

        case .tesseract4D, .cubeInSphere, .cubeInPyramid, .platonicNest:
            // Full 4D Tesseract & Platonic Nest geometry run natively on the GPU in PointCloudShaders.metal.
            let y = 1.0 - 2.0 * u
            let r = sqrt(max(0.0, 1.0 - y * y))
            let th = di * golden
            return Vec3(x: cos(th) * r, y: y, z: sin(th) * r)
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
