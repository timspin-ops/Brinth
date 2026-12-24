import AVFoundation
import Foundation

final class AmbientAudioEngine {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let queue = DispatchQueue(label: "com.timspinops.brinth.audio")

    private var activeSoundscape: Soundscape = .silence
    private var targetGain: Float = 0.0
    private var currentGain: Float = 0.0
    private var isRunning = false
    private var breathIntensity: Float = 0.5

    // DSP state (accessed on render thread)
    private var sampleRate: Double = 44100.0
    private var timePhase: Double = 0.0
    private var pink0: Float = 0
    private var pink1: Float = 0
    private var pink2: Float = 0
    private var brown: Float = 0
    private var lpState: Float = 0
    private var dropEnv: Float = 0
    private var dropPhase: Double = 0
    private var dropFreq: Double = 900
    private var rngState: UInt64 = 0x9E3779B97F4A7C15

    init() {
        configureSession()
    }

    private func configureSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true, options: [])
        } catch {
            // Audio session may fail in simulators or restricted environments; stay silent safely.
        }
    }

    func setSoundscape(_ soundscape: Soundscape) {
        queue.async { [weak self] in
            guard let self else { return }
            self.activeSoundscape = soundscape
            if soundscape == .silence {
                self.targetGain = 0.0
            } else {
                self.startIfNeeded()
                self.targetGain = self.baseGain(for: soundscape)
            }
        }
    }

    func setBreathIntensity(_ intensity: Float) {
        breathIntensity = max(0.0, min(1.0, intensity))
    }

    func stop() {
        queue.async { [weak self] in
            guard let self else { return }
            self.targetGain = 0.0
        }
    }

    func pauseEngine() {
        queue.async { [weak self] in
            guard let self else { return }
            self.targetGain = 0.0
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
                guard let self else { return }
                if self.targetGain <= 0.001 && self.engine.isRunning {
                    self.engine.pause()
                }
            }
        }
    }

    private func baseGain(for soundscape: Soundscape) -> Float {
        switch soundscape {
        case .ocean: return 0.28
        case .rain: return 0.24
        case .drone: return 0.20
        case .silence: return 0.0
        }
    }

    private func startIfNeeded() {
        guard !isRunning else {
            if !engine.isRunning {
                try? engine.start()
            }
            return
        }

        let format = engine.outputNode.inputFormat(forBus: 0)
        sampleRate = format.sampleRate > 0 ? format.sampleRate : 44100.0
        let renderFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2)
        guard let renderFormat else { return }

        let node = AVAudioSourceNode(format: renderFormat) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let leftBuf = ablPointer[0].mData?.assumingMemoryBound(to: Float.self)
            let rightBuf = ablPointer.count > 1 ? ablPointer[1].mData?.assumingMemoryBound(to: Float.self) : nil

            let invSR = 1.0 / self.sampleRate
            let mode = self.activeSoundscape
            let target = self.targetGain
            let breath = self.breathIntensity

            for frame in 0..<Int(frameCount) {
                self.currentGain += (target - self.currentGain) * 0.00025
                let g = self.currentGain

                if g < 0.0001 {
                    leftBuf?[frame] = 0
                    rightBuf?[frame] = 0
                    continue
                }

                self.timePhase += invSR
                let white = self.nextWhiteNoise()
                var sampleL: Float = 0
                var sampleR: Float = 0

                switch mode {
                case .ocean:
                    self.brown = (self.brown + (0.018 * white)) / 1.018
                    let wave = 0.52 + 0.48 * Float(sin(self.timePhase * 2.0 * .pi * 0.11))
                    let breathMod = 0.72 + 0.28 * breath
                    let cutoff: Float = 0.045 + 0.055 * wave
                    self.lpState += cutoff * (self.brown * 3.2 - self.lpState)
                    let stereoDrift = Float(sin(self.timePhase * 0.27)) * 0.08
                    sampleL = self.lpState * wave * breathMod * (1.0 - stereoDrift)
                    sampleR = self.lpState * wave * breathMod * (1.0 + stereoDrift)

                case .rain:
                    self.pink0 = 0.997 * self.pink0 + white * 0.029
                    self.pink1 = 0.985 * self.pink1 + white * 0.032
                    self.pink2 = 0.950 * self.pink2 + white * 0.048
                    let pink = (self.pink0 + self.pink1 + self.pink2 + white * 0.018) * 1.4
                    self.lpState += 0.22 * (pink - self.lpState)

                    if self.dropEnv < 0.001 && self.nextUnitRandom() > 0.99993 {
                        self.dropEnv = 0.12 + Float(self.nextUnitRandom()) * 0.12
                        self.dropFreq = 680.0 + self.nextUnitRandom() * 820.0
                        self.dropPhase = 0
                    }
                    var drop: Float = 0
                    if self.dropEnv >= 0.001 {
                        self.dropPhase += 2.0 * .pi * self.dropFreq * invSR
                        drop = Float(sin(self.dropPhase)) * self.dropEnv
                        self.dropEnv *= 0.9986
                    }
                    sampleL = self.lpState * 0.72 + drop * 0.45
                    sampleR = self.lpState * 0.68 + drop * 0.35

                case .drone:
                    // Soft Lydian glass chord: C3, G3, D4, F#4
                    let t = self.timePhase
                    let swell = 0.70 + 0.30 * Float(sin(t * 2.0 * .pi * 0.085))
                    let breathMod = 0.75 + 0.25 * breath
                    let s1 = sin(2.0 * .pi * 130.81 * t) * 0.38
                    let s2 = sin(2.0 * .pi * 196.00 * t + 0.4) * 0.25
                    let s3 = sin(2.0 * .pi * 293.66 * t + 1.1) * 0.14
                    let s4 = sin(2.0 * .pi * 369.99 * t + 2.0) * 0.08
                    let sDetune = sin(2.0 * .pi * 131.18 * t) * 0.16
                    let combined = Float(s1 + s2 + s3 + s4 + sDetune) * swell * breathMod
                    sampleL = combined
                    sampleR = Float(s1 + s2 * 0.95 + s3 * 1.08 + s4 * 0.9 + sin(2.0 * .pi * 196.32 * t) * 0.12) * swell * breathMod

                case .silence:
                    sampleL = 0
                    sampleR = 0
                }

                leftBuf?[frame] = max(-0.95, min(0.95, sampleL * g))
                rightBuf?[frame] = max(-0.95, min(0.95, sampleR * g))
            }

            return noErr
        }

        sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: renderFormat)
        do {
            try engine.start()
            isRunning = true
        } catch {
            isRunning = false
        }
    }

    private func nextUnitRandom() -> Double {
        rngState &+= 0x9E3779B97F4A7C15
        var z = rngState
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        z = z ^ (z >> 31)
        return Double(z & 0x1FFFFFFFFFFFFF) / Double(0x1FFFFFFFFFFFFF)
    }

    private func nextWhiteNoise() -> Float {
        Float(nextUnitRandom() * 2.0 - 1.0)
    }
}
