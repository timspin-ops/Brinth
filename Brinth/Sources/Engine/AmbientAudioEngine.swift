import AVFoundation
import Foundation

final class AmbientAudioEngine {
    private var player: AVAudioPlayer?
    private var currentSoundscape: Soundscape = .silence
    private var isActive = false
    private var swellEnabled = true
    private var baseVolume: Float = 0.85
    private var targetVolume: Float = 0.0
    private var smoothedVolume: Float = 0.0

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

    func setSoundscape(_ soundscape: Soundscape, swellEnabled: Bool = true) {
        self.swellEnabled = swellEnabled
        if soundscape == .silence {
            stop()
            currentSoundscape = .silence
            return
        }

        configureSession()

        if soundscape != currentSoundscape || player == nil {
            player?.stop()
            player = nil
            currentSoundscape = soundscape

            if let name = soundscape.bundleFileName,
               let ext = soundscape.bundleFileExtension,
               let url = Bundle.main.url(forResource: name, withExtension: ext)
                   ?? Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Audio") {
                do {
                    let p = try AVAudioPlayer(contentsOf: url)
                    p.numberOfLoops = -1
                    p.volume = 0.0
                    p.prepareToPlay()
                    player = p
                } catch {
                    player = nil
                }
            }
        }

        isActive = true
        if let player, !player.isPlaying {
            player.volume = smoothedVolume
            player.play()
        }
        targetVolume = baseVolume * 0.45
    }

    /// True breath-synced VOLUME SWELL guidance:
    /// Inhale fills the room (quiet -> loud), Hold suspends softly, Exhale empties (loud -> quiet).
    func updateBreathSwell(phase: BreathPhaseKind, progress: Double, swellEnabled: Bool) {
        self.swellEnabled = swellEnabled
        guard isActive, let player else { return }

        let eased = 0.5 - 0.5 * cos(max(0.0, min(1.0, progress)) * .pi)
        if !swellEnabled {
            targetVolume = baseVolume * 0.72
        } else {
            switch phase {
            case .inhale:
                targetVolume = Float(0.14 + eased * 0.86) * baseVolume
            case .topUp:
                targetVolume = Float(0.88 + eased * 0.12) * baseVolume
            case .hold:
                targetVolume = 0.84 * baseVolume
            case .exhale:
                targetVolume = Float(1.00 - eased * 0.86) * baseVolume
            case .rest:
                targetVolume = 0.14 * baseVolume
            }
        }

        // Smooth glide prevents any stepping or clicks
        smoothedVolume += (targetVolume - smoothedVolume) * 0.16
        player.volume = max(0.0, min(1.0, smoothedVolume))
    }

    func setBreathIntensity(_ intensity: Float) {
        guard isActive, let player, !swellEnabled else { return }
        player.volume = baseVolume * 0.72
    }

    func triggerPhaseCue(_ phase: BreathPhaseKind) {
        // Gentle volume anchor reset happens smoothly via updateBreathSwell
    }

    func stop() {
        isActive = false
        targetVolume = 0.0
        player?.setVolume(0.0, fadeDuration: 0.35)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.40) { [weak self] in
            guard let self, !self.isActive else { return }
            self.player?.stop()
            self.smoothedVolume = 0.0
        }
    }

    func pauseEngine() {
        stop()
    }
}
