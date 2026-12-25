import AVFoundation
import Foundation

final class AmbientAudioEngine {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let queue = DispatchQueue(label: "com.timspinops.brinth.audio")
    private var pendingPauseWorkItem: DispatchWorkItem?

    private var activeSoundscape: Soundscape = .silence
    private var targetGain: Float = 0.0
    private var currentGain: Float = 0.0
    private var isRunning = false
    private var breathIntensity: Float = 0.6

    // Auralite-style sound-guided breath cues (pitch swell + transition chime!)
    private var guidePitchFactor: Double = 1.0
    private var targetPitchFactor: Double = 1.0
    private var chimeEnv: Float = 0.0
    private var chimePhase: Double = 0.0
    private var chimeFreq: Double = 392.0 // G4 default
    private var guideTonePhase: Double = 0.0
    private var guideTonePhase2: Double = 0.0

    // DSP state (accessed on render thread)
    private var sampleRate: Double = 44100.0
    private var timePhase: Double = 0.0
    private var pink0: Float = 0
    private var pink1: Float = 0
    private var pink2: Float = 0
    private var brown: Float = 0
    private var lpState: Float = 0
    private var lpStateR: Float = 0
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
            // Safe silent fallback
        }
    }

    func setSoundscape(_ soundscape: Soundscape) {
        queue.async { [weak self] in
            guard let self else { return }
            self.pendingPauseWorkItem?.cancel()
            self.pendingPauseWorkItem = nil

            self.activeSoundscape = soundscape
            if soundscape == .silence {
                self.targetGain = 0.0
            } else {
                self.configureSession()
                self.startIfNeeded()
                self.targetGain = self.baseGain(for: soundscape)
            }
        }
    }

    func setBreathIntensity(_ intensity: Float) {
        breathIntensity = max(0.0, min(1.0, intensity))
        // Smooth harmonic lift as lungs fill, gentle descent on exhale
        targetPitchFactor = 0.90 + Double(breathIntensity) * 0.28
    }

    /// Triggers a gentle resonant glass chime & pitch target on every breath phase change
    /// so users can breathe with their eyes completely closed.
    func triggerPhaseCue(_ phase: BreathPhaseKind) {
        switch phase {
        case .inhale:
            chimeFreq = 392.00 // G4 — warm upward invitation
            chimeEnv = 0.26
            targetPitchFactor = 1.18
        case .topUp:
            chimeFreq = 493.88 // B4 — gentle lift
            chimeEnv = 0.16
            targetPitchFactor = 1.25
        case .hold, .rest:
            chimeFreq = 587.33 // D5 — luminous calm suspension
            chimeEnv = 0.18
            targetPitchFactor = 1.12
        case .exhale:
            chimeFreq = 293.66 // D4 — soft grounded release
            chimeEnv = 0.24
            targetPitchFactor = 0.90
        }
        chimePhase = 0.0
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
            self.pendingPauseWorkItem?.cancel()
            let item = DispatchWorkItem { [weak self] in
                guard let self else { return }
                if self.targetGain <= 0.001 && self.engine.isRunning {
                    self.engine.pause()
                }
            }
            self.pendingPauseWorkItem = item
            self.queue.asyncAfter(deadline: .now() + 0.55, execute: item)
        }
    }

    private func baseGain(for soundscape: Soundscape) -> Float {
        switch soundscape {
        case .ocean: return 0.72
        case .rain: return 0.62
        case .drone: return 0.56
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

        let outFormat = engine.outputNode.outputFormat(forBus: 0)
        sampleRate = outFormat.sampleRate > 0 ? outFormat.sampleRate : 44100.0
        guard let renderFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else {
            return
        }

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
                self.currentGain += (target - self.currentGain) * 0.0005
                self.guidePitchFactor += (self.targetPitchFactor - self.guidePitchFactor) * 0.00008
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

                // Subtle breath-guided harmonic shimmer (gives clear rise/hold/fall audio cue!)
                let baseFreq = 196.0 * self.guidePitchFactor
                self.guideTonePhase += 2.0 * .pi * baseFreq * invSR
                self.guideTonePhase2 += 2.0 * .pi * (baseFreq * 1.5) * invSR
                let guidePulse = Float(sin(self.guideTonePhase) * 0.14 + sin(self.guideTonePhase2) * 0.06) * (0.35 + 0.65 * breath)

                // Soft singing-bowl transition chime on phase boundaries
                var chime: Float = 0
                if self.chimeEnv > 0.0008 {
                    self.chimePhase += 2.0 * .pi * self.chimeFreq * invSR
                    chime = Float(sin(self.chimePhase) + 0.25 * sin(self.chimePhase * 2.0)) * self.chimeEnv
                    self.chimeEnv *= 0.99988
                }

                switch mode {
                case .ocean:
                    self.brown = (self.brown + (0.032 * white)) / 1.032
                    let wave = 0.35 + 0.65 * breath // tide literally breathes with you!
                    let surfBody = self.brown * 4.2
                    let surfFoam = white * 0.20 * (wave * wave)
                    let raw = surfBody + surfFoam
                    let cutoff: Float = 0.09 + 0.24 * wave
                    self.lpState += cutoff * (raw - self.lpState)
                    self.lpStateR += (cutoff * 0.92) * ((raw * 0.96 + surfFoam * 0.12) - self.lpStateR)
                    sampleL = self.lpState * wave + guidePulse + chime
                    sampleR = self.lpStateR * wave + guidePulse + chime

                case .rain:
                    self.pink0 = 0.997 * self.pink0 + white * 0.045
                    self.pink1 = 0.985 * self.pink1 + white * 0.055
                    self.pink2 = 0.950 * self.pink2 + white * 0.075
                    let pink = (self.pink0 + self.pink1 + self.pink2 + white * 0.06) * 1.50
                    self.lpState += (0.20 + 0.22 * breath) * (pink - self.lpState)

                    if self.dropEnv < 0.001 && self.nextUnitRandom() > 0.99985 {
                        self.dropEnv = 0.16 + Float(self.nextUnitRandom()) * 0.16
                        self.dropFreq = 720.0 + self.nextUnitRandom() * 980.0
                        self.dropPhase = 0
                    }
                    var drop: Float = 0
                    if self.dropEnv >= 0.001 {
                        self.dropPhase += 2.0 * .pi * self.dropFreq * invSR
                        drop = Float(sin(self.dropPhase)) * self.dropEnv
                        self.dropEnv *= 0.9985
                    }
                    let rainMod = 0.58 + 0.42 * breath
                    sampleL = (self.lpState * 0.72 * rainMod) + drop * 0.45 + guidePulse + chime
                    sampleR = (self.lpState * 0.68 * rainMod) + drop * 0.35 + guidePulse + chime

                case .drone:
                    let t = self.timePhase
                    let swell = 0.45 + 0.55 * breath
                    let s1 = sin(2.0 * .pi * 196.00 * self.guidePitchFactor * t) * 0.30
                    let s2 = sin(2.0 * .pi * 293.66 * self.guidePitchFactor * t + 0.4) * 0.24
                    let s3 = sin(2.0 * .pi * 440.00 * t + 1.1) * 0.14
                    let sDetune = sin(2.0 * .pi * 294.20 * self.guidePitchFactor * t) * 0.12
                    sampleL = Float(s1 + s2 + s3 + sDetune) * swell + chime
                    sampleR = Float(s1 + s2 * 0.95 + s3 * 1.08 + sin(2.0 * .pi * 196.55 * self.guidePitchFactor * t) * 0.14) * swell + chime

                case .silence:
                    sampleL = 0
                    sampleR = 0
                }

                leftBuf?[frame] = max(-0.92, min(0.92, sampleL * g))
                rightBuf?[frame] = max(-0.92, min(0.92, sampleR * g))
            }

            return noErr
        }

        sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: renderFormat)
        engine.prepare()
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
