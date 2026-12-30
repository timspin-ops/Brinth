import Metal
import MetalKit
import SwiftUI
import UIKit

private struct MetalParticle {
    var pos: SIMD4<Float>
    var offset: SIMD4<Float>
    var offsetVel: SIMD4<Float>
}

private struct MetalUniforms {
    var resolution: SIMD2<Float> = .zero
    var touchPos: SIMD2<Float> = .zero
    var touchVel: SIMD2<Float> = .zero
    var time: Float = 0
    var dt: Float = 1.0 / 60.0
    var fill: Float = 0.5
    var morphBlend: Float = 0
    var evolution: Float = 0
    var huePhase: Float = 0
    var sessionSeed: Float = 0
    var isTouching: UInt32 = 0
    var formA: UInt32 = 0
    var formB: UInt32 = 1
    var particleCount: UInt32 = 40000
    var digitMorph: Float = 0.0
    var rotY: Float = 0.0
    var rotX: Float = 0.0
}

final class InteractiveMTKView: MTKView {
    var onTouchUpdate: ((Bool, CGPoint, CGPoint) -> Void)?
    private var lastTouchPoint: CGPoint?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let pt = touch.location(in: self)
        lastTouchPoint = pt
        onTouchUpdate?(true, pt, .zero)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let pt = touch.location(in: self)
        let prev = lastTouchPoint ?? pt
        let vel = CGPoint(
            x: max(-480, min(480, (pt.x - prev.x) * 28)),
            y: max(-480, min(480, (pt.y - prev.y) * 28))
        )
        lastTouchPoint = pt
        onTouchUpdate?(true, pt, vel)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        lastTouchPoint = nil
        onTouchUpdate?(false, .zero, .zero)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        lastTouchPoint = nil
        onTouchUpdate?(false, .zero, .zero)
    }
}

final class MetalPointCloudRenderer: NSObject, MTKViewDelegate {
    let device: MTLDevice
    let commandQueue: MTLCommandQueue
    let computePipeline: MTLComputePipelineState
    let renderPipeline: MTLRenderPipelineState
    let reflectionPipeline: MTLRenderPipelineState
    let particleBuffer: MTLBuffer
    let digitTargetBuffer: MTLBuffer

    let particleCount: Int = 40_000

    // Live inputs updated from SwiftUI
    var breathScale: CGFloat = 0.78
    var isRunning: Bool = false
    var sessionOrder: [SacredGeometryForm] = SacredGeometryForm.allCases
    var sessionSeed: Double = 0
    var morphText: String? = nil

    // Smooth monotonic internal clock state
    private var lastTimestamp: CFTimeInterval = 0
    private var smoothedFill: Float = 0.48
    private var morphClock: Double = 0
    private var huePhase: Float = 0
    private var elapsed: Float = 0
    private var smoothedDigitMorph: Float = 0
    private var lastMorphText: String = ""
    private var accumulatedRotY: Float = 0
    private var currentRotX: Float = 0.26

    // Smooth abstract flow deck (8 luminous non-object wave/silk fields, never repeats!)
    private var chapterDeck: [Int] = Array(0..<8).shuffled()
    private var deckPosition: Int = 0
    private var epochCount: Int = 0
    private var lastChapterRawIdx: Int = 0

    // Touch state
    var isTouching = false
    var touchPoint: CGPoint = .zero
    var touchVelocity: CGPoint = .zero

    init?(mtkView: MTKView) {
        guard let dev = mtkView.device ?? MTLCreateSystemDefaultDevice(),
              let queue = dev.makeCommandQueue(),
              let library = dev.makeDefaultLibrary(),
              let updateFunc = library.makeFunction(name: "updateParticles"),
              let vertFunc = library.makeFunction(name: "vertexParticles"),
              let reflectFunc = library.makeFunction(name: "vertexReflection"),
              let fragFunc = library.makeFunction(name: "fragmentParticles") else {
            return nil
        }

        self.device = dev
        self.commandQueue = queue

        do {
            self.computePipeline = try dev.makeComputePipelineState(function: updateFunc)

            let desc = MTLRenderPipelineDescriptor()
            desc.vertexFunction = vertFunc
            desc.fragmentFunction = fragFunc
            desc.colorAttachments[0].pixelFormat = mtkView.colorPixelFormat
            // True additive glowing stardust blending over transparent backdrop!
            desc.colorAttachments[0].isBlendingEnabled = true
            desc.colorAttachments[0].rgbBlendOperation = .add
            desc.colorAttachments[0].alphaBlendOperation = .add
            desc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
            desc.colorAttachments[0].destinationRGBBlendFactor = .one
            desc.colorAttachments[0].sourceAlphaBlendFactor = .sourceAlpha
            desc.colorAttachments[0].destinationAlphaBlendFactor = .one

            self.renderPipeline = try dev.makeRenderPipelineState(descriptor: desc)

            desc.vertexFunction = reflectFunc
            self.reflectionPipeline = try dev.makeRenderPipelineState(descriptor: desc)
        } catch {
            return nil
        }

        var initial = [MetalParticle]()
        initial.reserveCapacity(particleCount)
        for i in 0..<particleCount {
            let seed = Float.random(in: 0...1)
            let layer = Float(i % 4)
            initial.append(
                MetalParticle(
                    pos: SIMD4<Float>(Float.random(in: -0.6...0.6), Float.random(in: -0.6...0.6), Float.random(in: -0.6...0.6), seed),
                    offset: SIMD4<Float>(0, 0, layer, 0),
                    offsetVel: .zero
                )
            )
        }

        guard let buf = dev.makeBuffer(
            bytes: initial,
            length: MemoryLayout<MetalParticle>.stride * particleCount,
            options: .storageModeShared
        ), let digitBuf = dev.makeBuffer(
            length: MemoryLayout<SIMD4<Float>>.stride * particleCount,
            options: .storageModeShared
        ) else {
            return nil
        }
        self.particleBuffer = buf
        self.digitTargetBuffer = digitBuf

        super.init()
    }

    /// Rasterizes a time string (e.g. "9:00") into 40,000 crisp 3D particle target coordinates on the fly.
    private func updateDigitTargets(for text: String) {
        let imgW = 240
        let imgH = 96
        var pixels = [UInt8](repeating: 0, count: imgW * imgH)

        let colorSpace = CGColorSpaceCreateDeviceGray()
        guard let ctx = CGContext(
            data: &pixels,
            width: imgW,
            height: imgH,
            bitsPerComponent: 8,
            bytesPerRow: imgW,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else { return }

        ctx.setFillColor(gray: 0.0, alpha: 1.0)
        ctx.fill(CGRect(x: 0, y: 0, width: imgW, height: imgH))

        let font = UIFont.monospacedDigitSystemFont(ofSize: 66, weight: .semibold)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.white
        ]
        let nsStr = text as NSString
        let strSize = nsStr.size(withAttributes: attrs)
        let drawOrigin = CGPoint(x: (CGFloat(imgW) - strSize.width) * 0.5, y: (CGFloat(imgH) - strSize.height) * 0.5)

        UIGraphicsPushContext(ctx)
        nsStr.draw(at: drawOrigin, withAttributes: attrs)
        UIGraphicsPopContext()

        var hits: [SIMD2<Float>] = []
        hits.reserveCapacity(8000)
        for y in 0..<imgH {
            for x in 0..<imgW {
                if pixels[y * imgW + x] > 120 {
                    let nx = (Float(x) / Float(imgW) - 0.5) * 2.15
                    let ny = (Float(y) / Float(imgH) - 0.5) * 0.86
                    hits.append(SIMD2<Float>(nx, ny))
                }
            }
        }
        guard !hits.isEmpty else { return }

        let ptr = digitTargetBuffer.contents().bindMemory(to: SIMD4<Float>.self, capacity: particleCount)
        let hitCount = hits.count
        for i in 0..<particleCount {
            let p = hits[(i * 7 + (i % 13) * 3) % hitCount]
            let jx = Float.random(in: -0.012...0.012)
            let jy = Float.random(in: -0.012...0.012)
            let jz = Float.random(in: -0.06...0.06)
            ptr[i] = SIMD4<Float>(p.x + jx, p.y + jy, jz, 0)
        }
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let rpd = view.currentRenderPassDescriptor,
              let cmdBuffer = commandQueue.makeCommandBuffer() else {
            return
        }

        let now = CACurrentMediaTime()
        let rawDt = lastTimestamp > 0 ? (now - lastTimestamp) : (1.0 / 60.0)
        let dt = Float(max(0.001, min(0.033, rawDt)))
        lastTimestamp = now
        elapsed += dt

        let targetFill: Float = isRunning
            ? Float(max(0.0, min(1.0, (breathScale - 0.62) / 0.42)))
            : (0.48 + 0.34 * sin(elapsed * 0.50 + Float(sessionSeed)))
        smoothedFill += (targetFill - smoothedFill) * min(1.0, dt * 6.5)

        // True non-repeating shuffled progression: plays all 120 unique parametric sculptures
        // (36+ continuous minutes!), then reshuffles a brand-new order with zero back-to-back repeats!
        morphClock += Double(dt) / 18.0
        huePhase += dt * 0.055

        let chapterCount = 8
        let cyclePos = morphClock
        let rawIdx = Int(floor(cyclePos))
        if rawIdx != lastChapterRawIdx {
            lastChapterRawIdx = rawIdx
            deckPosition += 1
            if deckPosition >= chapterCount - 1 {
                let lastShown = chapterDeck[deckPosition % chapterCount]
                var nextDeck = Array(0..<chapterCount).shuffled()
                if nextDeck.first == lastShown {
                    nextDeck.swapAt(0, nextDeck.count - 1)
                }
                // Keep the currently visible sculpture at index 0 for a seamless transition!
                if let idx = nextDeck.firstIndex(of: lastShown) {
                    nextDeck.swapAt(0, idx)
                }
                chapterDeck = nextDeck
                deckPosition = 0
                epochCount += 1
            }
        }

        let idxA = chapterDeck[deckPosition % chapterCount]
        let idxB = chapterDeck[(deckPosition + 1) % chapterCount]
        let frac = cyclePos - floor(cyclePos)
        let v = max(0.0, min(1.0, (frac - 0.35) / 0.65))
        let morphBlend: Double = (frac < 0.35) ? 0.0 : (v * v * (3.0 - 2.0 * v))
        let epoch = epochCount

        // Gentle, languid stardust morph into & out of countdown numerals (~3s dissolve, zero rushing!)
        if let text = morphText, !text.isEmpty {
            if text != lastMorphText {
                lastMorphText = text
                updateDigitTargets(for: text)
            }
            smoothedDigitMorph += (1.0 - smoothedDigitMorph) * min(1.0, dt * 0.65)
        } else {
            smoothedDigitMorph += (0.0 - smoothedDigitMorph) * min(1.0, dt * 0.55)
        }

        // Gently slow rotation to face straight forward when displaying countdown numerals —
        // NEVER unwind accumulated angle (prevents wild spinning!).
        let rotWeight = max(0.0, 1.0 - smoothedDigitMorph)
        if smoothedDigitMorph > 0.01 {
            // Find shortest angle to 0 (mod 2*pi) -> never more than half a gentle turn!
            let twoPi = Float.pi * 2.0
            let mod = accumulatedRotY.truncatingRemainder(dividingBy: twoPi)
            let shortest = mod > .pi ? (mod - twoPi) : (mod < -.pi ? (mod + twoPi) : mod)
            accumulatedRotY = shortest * (1.0 - min(1.0, dt * 1.1))
        } else {
            accumulatedRotY += dt * 0.14 * rotWeight
        }
        let targetRotX: Float = (0.28 + sin(elapsed * 0.12 + Float(sessionSeed)) * 0.20) * rotWeight
        currentRotX += (targetRotX - currentRotX) * min(1.0, dt * 1.4)

        let viewSize = view.bounds.size
        var uniforms = MetalUniforms(
            resolution: SIMD2<Float>(Float(max(1, viewSize.width)), Float(max(1, viewSize.height))),
            touchPos: SIMD2<Float>(Float(touchPoint.x), Float(touchVelocity.y == 0 ? touchPoint.y : touchPoint.y)),
            touchVel: SIMD2<Float>(Float(touchVelocity.x), Float(touchVelocity.y)),
            time: elapsed,
            dt: dt,
            fill: smoothedFill,
            morphBlend: Float(morphBlend),
            evolution: Float(Double(epoch) * 0.35 + sessionSeed * 0.14),
            huePhase: huePhase,
            sessionSeed: Float(sessionSeed),
            isTouching: isTouching ? 1 : 0,
            formA: UInt32(idxA),
            formB: UInt32(idxB),
            particleCount: UInt32(particleCount),
            digitMorph: smoothedDigitMorph,
            rotY: accumulatedRotY,
            rotX: currentRotX
        )

        // 1. GPU Compute pass: update all 40,000 particles in parallel
        if let computeEncoder = cmdBuffer.makeComputeCommandEncoder() {
            computeEncoder.setComputePipelineState(computePipeline)
            computeEncoder.setBuffer(particleBuffer, offset: 0, index: 0)
            computeEncoder.setBytes(&uniforms, length: MemoryLayout<MetalUniforms>.stride, index: 1)
            computeEncoder.setBuffer(digitTargetBuffer, offset: 0, index: 2)

            let tgSize = min(computePipeline.maxTotalThreadsPerThreadgroup, 256)
            let threadCount = MTLSize(width: particleCount, height: 1, depth: 1)
            let threadsPerGroup = MTLSize(width: tgSize, height: 1, depth: 1)
            computeEncoder.dispatchThreads(threadCount, threadsPerThreadgroup: threadsPerGroup)
            computeEncoder.endEncoding()
        }

        // 2. Render pass: transparent background + additive bokeh stardust glow
        rpd.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0)
        rpd.colorAttachments[0].loadAction = .clear
        rpd.colorAttachments[0].storeAction = .store

        if let renderEncoder = cmdBuffer.makeRenderCommandEncoder(descriptor: rpd) {
            // Subtle shimmering landscape/water reflection pass beneath the cloud
            renderEncoder.setRenderPipelineState(reflectionPipeline)
            renderEncoder.setVertexBuffer(particleBuffer, offset: 0, index: 0)
            renderEncoder.setVertexBytes(&uniforms, length: MemoryLayout<MetalUniforms>.stride, index: 1)
            renderEncoder.drawPrimitives(type: .point, vertexStart: 0, vertexCount: particleCount)

            // Primary luminous abstract field
            renderEncoder.setRenderPipelineState(renderPipeline)
            renderEncoder.setVertexBuffer(particleBuffer, offset: 0, index: 0)
            renderEncoder.setVertexBytes(&uniforms, length: MemoryLayout<MetalUniforms>.stride, index: 1)
            renderEncoder.drawPrimitives(type: .point, vertexStart: 0, vertexCount: particleCount)
            renderEncoder.endEncoding()
        }

        touchVelocity = CGPoint(x: touchVelocity.x * 0.85, y: touchVelocity.y * 0.85)

        cmdBuffer.present(drawable)
        cmdBuffer.commit()
    }
}

struct MetalPointCloudView: UIViewRepresentable {
    let breathScale: CGFloat
    let isRunning: Bool
    let world: SanctuaryWorld
    let sessionOrder: [SacredGeometryForm]
    let sessionSeed: Double
    var morphText: String? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> InteractiveMTKView {
        let mtkView = InteractiveMTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())
        mtkView.isOpaque = false
        mtkView.backgroundColor = .clear
        mtkView.clearColor = MTLClearColorMake(0, 0, 0, 0)
        mtkView.colorPixelFormat = .bgra8Unorm
        mtkView.preferredFramesPerSecond = 120
        mtkView.enableSetNeedsDisplay = false
        mtkView.isPaused = false
        mtkView.isMultipleTouchEnabled = false

        if let renderer = MetalPointCloudRenderer(mtkView: mtkView) {
            context.coordinator.renderer = renderer
            mtkView.delegate = renderer
            mtkView.onTouchUpdate = { [weak renderer] touching, pt, vel in
                renderer?.isTouching = touching
                renderer?.touchPoint = pt
                if touching {
                    renderer?.touchVelocity = vel
                }
            }
        }

        return mtkView
    }

    func updateUIView(_ uiView: InteractiveMTKView, context: Context) {
        guard let renderer = context.coordinator.renderer else { return }
        renderer.breathScale = breathScale
        renderer.isRunning = isRunning
        renderer.sessionOrder = sessionOrder
        renderer.sessionSeed = sessionSeed
        renderer.morphText = morphText
    }

    final class Coordinator {
        var renderer: MetalPointCloudRenderer?
    }
}
