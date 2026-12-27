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
    var pad0: UInt32 = 0
    var pad1: UInt32 = 0
    var pad2: UInt32 = 0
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
    let particleBuffer: MTLBuffer

    let particleCount: Int = 40_000

    // Live inputs updated from SwiftUI
    var breathScale: CGFloat = 0.78
    var isRunning: Bool = false
    var sessionOrder: [SacredGeometryForm] = SacredGeometryForm.allCases
    var sessionSeed: Double = 0

    // Smooth monotonic internal clock state
    private var lastTimestamp: CFTimeInterval = 0
    private var smoothedFill: Float = 0.48
    private var morphClock: Double = 0
    private var huePhase: Float = 0
    private var elapsed: Float = 0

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
        ) else {
            return nil
        }
        self.particleBuffer = buf

        super.init()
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

        // Continuous ordered sacred Genesis progression (9 mathematically nested stages!)
        // 12s serene dwell on each stage + 8s silky morph = 20s per stage, looping gently!
        morphClock += Double(dt) / 20.0
        huePhase += dt * 0.065

        let stageCount = 9
        let cyclePos = morphClock
        let rawIdx = Int(floor(cyclePos))
        let epoch = rawIdx / stageCount
        let idxA = rawIdx % stageCount
        let idxB = (idxA + 1) % stageCount
        let frac = cyclePos - floor(cyclePos)
        let morphBlend: Double
        if frac < 0.60 {
            morphBlend = 0.0
        } else {
            let v = max(0.0, min(1.0, (frac - 0.60) / 0.40))
            morphBlend = v * v * (3.0 - 2.0 * v)
        }

        let viewSize = view.bounds.size
        var uniforms = MetalUniforms(
            resolution: SIMD2<Float>(Float(max(1, viewSize.width)), Float(max(1, viewSize.height))),
            touchPos: SIMD2<Float>(Float(touchPoint.x), Float(touchPoint.y)),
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
            particleCount: UInt32(particleCount)
        )

        // 1. GPU Compute pass: update all 40,000 particles in parallel
        if let computeEncoder = cmdBuffer.makeComputeCommandEncoder() {
            computeEncoder.setComputePipelineState(computePipeline)
            computeEncoder.setBuffer(particleBuffer, offset: 0, index: 0)
            computeEncoder.setBytes(&uniforms, length: MemoryLayout<MetalUniforms>.stride, index: 1)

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
    }

    final class Coordinator {
        var renderer: MetalPointCloudRenderer?
    }
}
