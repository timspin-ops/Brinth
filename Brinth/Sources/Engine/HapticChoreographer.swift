import CoreHaptics
import UIKit

@MainActor
final class HapticChoreographer {
    private var engine: CHHapticEngine?
    private let softImpact = UIImpactFeedbackGenerator(style: .soft)
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let selection = UISelectionFeedbackGenerator()
    var isEnabled: Bool = true

    init() {
        softImpact.prepare()
        lightImpact.prepare()
        selection.prepare()
        prepareCoreHaptics()
    }

    private func prepareCoreHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let eng = try CHHapticEngine()
            eng.isAutoShutdownEnabled = true
            try eng.start()
            engine = eng
        } catch {
            engine = nil
        }
    }

    func playSelection() {
        guard isEnabled else { return }
        selection.selectionChanged()
    }

    func playPhaseCue(_ phase: BreathPhaseKind, duration: Double) {
        guard isEnabled else { return }
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics, let engine else {
            switch phase {
            case .inhale, .topUp: softImpact.impactOccurred(intensity: 0.65)
            case .exhale: softImpact.impactOccurred(intensity: 0.40)
            case .hold, .rest: lightImpact.impactOccurred(intensity: 0.30)
            }
            return
        }

        do {
            try engine.start()
            var events: [CHHapticEvent] = []

            switch phase {
            case .inhale:
                let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.32)
                let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.18)
                events.append(CHHapticEvent(eventType: .hapticTransient, parameters: [intensity, sharpness], relativeTime: 0))
                let swellDur = min(max(0.6, duration * 0.72), 4.0)
                let cont = CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.22),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.12)
                    ],
                    relativeTime: 0.08,
                    duration: swellDur
                )
                events.append(cont)

            case .topUp:
                events.append(CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.42),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.28)
                    ],
                    relativeTime: 0
                ))

            case .hold, .rest:
                events.append(CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.18),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.10)
                    ],
                    relativeTime: 0
                ))

            case .exhale:
                events.append(CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.26),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.08)
                    ],
                    relativeTime: 0
                ))
            }

            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            softImpact.impactOccurred(intensity: 0.45)
        }
    }

    func playCompletion() {
        guard isEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
}
