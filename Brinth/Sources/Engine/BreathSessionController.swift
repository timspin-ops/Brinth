import Combine
import Foundation
import SwiftUI

@MainActor
final class BreathSessionController: ObservableObject {
    @Published var isRunning = false
    @Published var currentPhase: BreathPhaseKind = .inhale
    @Published var phaseElapsed: Double = 0
    @Published var phaseDuration: Double = 5.5
    @Published var orbScale: CGFloat = 0.62
    @Published var sessionElapsed: Double = 0
    @Published var targetSeconds: Double = 180
    @Published var completedCycles: Int = 0
    @Published var activeRitual: BreathRitual = .coherent
    @Published var completedEntry: JournalEntry?

    private var timer: Timer?
    private var lastTick: Date = Date()
    private var phaseIndex: Int = 0
    private var phases: [BreathPhase] = []
    private var swellEnabled: Bool = true

    let audio = AmbientAudioEngine()
    let haptics = HapticChoreographer()

    var remainingSeconds: Int {
        max(0, Int(ceil(targetSeconds - sessionElapsed)))
    }

    var phaseProgress: Double {
        guard phaseDuration > 0 else { return 0 }
        return min(1.0, max(0.0, phaseElapsed / phaseDuration))
    }

    var sessionProgress: Double {
        guard targetSeconds > 0 else { return 0 }
        return min(1.0, max(0.0, sessionElapsed / targetSeconds))
    }

    func start(ritual: BreathRitual, minutes: Int, soundscape: Soundscape, hapticsEnabled: Bool, volumeSwellEnabled: Bool) {
        activeRitual = ritual
        phases = ritual.runtimePhases
        targetSeconds = Double(max(1, minutes) * 60)
        sessionElapsed = 0
        completedCycles = 0
        phaseIndex = 0
        phaseElapsed = 0
        completedEntry = nil
        haptics.isEnabled = hapticsEnabled
        swellEnabled = volumeSwellEnabled

        let first = phases[0]
        currentPhase = first.kind
        phaseDuration = first.duration
        orbScale = 0.62
        isRunning = true
        lastTick = Date()

        audio.setSoundscape(soundscape, swellEnabled: volumeSwellEnabled)
        audio.updateBreathSwell(phase: first.kind, progress: 0.0, swellEnabled: volumeSwellEnabled)
        haptics.playPhaseCue(first.kind, duration: first.duration)

        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
    }

    func stop(worldID: String, soundscapeID: String, recordIfMeaningful: Bool = true) {
        guard isRunning else { return }
        timer?.invalidate()
        timer = nil
        isRunning = false

        let elapsedInt = Int(sessionElapsed)
        withAnimation(.spring(response: 0.9, dampingFraction: 0.78)) {
            orbScale = 0.62
        }
        audio.pauseEngine()

        if recordIfMeaningful && elapsedInt >= 15 {
            haptics.playCompletion()
            completedEntry = JournalEntry(
                ritualName: activeRitual.name,
                worldID: worldID,
                soundscapeID: soundscapeID,
                durationSeconds: elapsedInt,
                cyclesCompleted: max(1, completedCycles)
            )
        }
    }

    func updateWorldAndSoundscape(soundscape: Soundscape, swellEnabled: Bool) {
        self.swellEnabled = swellEnabled
        if isRunning {
            audio.setSoundscape(soundscape, swellEnabled: swellEnabled)
        }
    }

    private func tick() {
        let now = Date()
        let dt = min(0.1, now.timeIntervalSince(lastTick))
        lastTick = now

        sessionElapsed += dt
        phaseElapsed += dt

        updateOrbScale()
        audio.updateBreathSwell(phase: currentPhase, progress: phaseProgress, swellEnabled: swellEnabled)

        if phaseElapsed >= phaseDuration {
            phaseElapsed -= phaseDuration
            phaseIndex = (phaseIndex + 1) % max(1, phases.count)
            if phaseIndex == 0 {
                completedCycles += 1
            }
            let next = phases[phaseIndex]
            currentPhase = next.kind
            phaseDuration = next.duration
            audio.triggerPhaseCue(next.kind)
            haptics.playPhaseCue(next.kind, duration: next.duration)
        }

        if sessionElapsed >= targetSeconds {
            let entry = JournalEntry(
                ritualName: activeRitual.name,
                worldID: "",
                soundscapeID: "",
                durationSeconds: Int(targetSeconds),
                cyclesCompleted: max(1, completedCycles + 1)
            )
            timer?.invalidate()
            timer = nil
            isRunning = false
            // Gentle 2-second drift-out fade instead of abrupt cutoff!
            audio.pauseEngine()
            haptics.playCompletion()
            withAnimation(.easeOut(duration: 2.2)) {
                orbScale = 0.62
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { [weak self] in
                guard let self, !self.isRunning else { return }
                self.completedEntry = entry
            }
        }
    }

    private func updateOrbScale() {
        let t = phaseProgress
        let eased = 0.5 - 0.5 * cos(t * .pi)
        let target: CGFloat
        switch currentPhase {
        case .inhale:
            target = 0.62 + CGFloat(eased) * 0.36
        case .topUp:
            target = 0.98 + CGFloat(eased) * 0.08
        case .hold:
            target = 1.00 + CGFloat(sin(phaseElapsed * 1.4)) * 0.015
        case .exhale:
            let startScale: CGFloat = activeRitual.id == "sigh" ? 1.06 : 1.00
            target = startScale - CGFloat(eased) * (startScale - 0.62)
        case .rest:
            target = 0.62 + CGFloat(sin(phaseElapsed * 1.2)) * 0.01
        }
        orbScale = target
    }
}
