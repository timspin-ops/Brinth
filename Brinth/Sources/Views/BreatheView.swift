import SwiftUI

struct BreatheView: View {
    @EnvironmentObject private var store: SanctuaryStore
    @ObservedObject var controller: BreathSessionController

    private let minuteOptions = [1, 2, 3, 5, 10]

    var body: some View {
        VStack(spacing: 0) {
            // Top editorial header
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Brinth")
                        .font(BrinthTheme.serif(30, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                    Text(store.selectedWorld.name)
                        .font(BrinthTheme.sans(12, weight: .medium))
                        .tracking(1.1)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)
                }

                Spacer()

                if controller.isRunning {
                    Text(formatTime(controller.remainingSeconds))
                        .font(BrinthTheme.sans(15, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(BrinthTheme.inkPrimary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .glassCard(cornerRadius: 18)
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: store.selectedSoundscape.systemImage)
                            .font(.system(size: 12, weight: .medium))
                        Text(store.selectedSoundscape.name)
                            .font(BrinthTheme.sans(12, weight: .medium))
                    }
                    .foregroundStyle(BrinthTheme.inkSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .glassCard(cornerRadius: 18)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)

            Spacer(minLength: 10)

            // Centerpiece living orb (tap or ripple to interact)
            LivingBreathOrb(
                scale: controller.isRunning ? controller.orbScale : 0.78,
                phaseLabel: controller.isRunning ? controller.currentPhase.label : store.selectedRitual.name,
                subtitle: controller.isRunning
                    ? "\(Int(ceil(max(0, controller.phaseDuration - controller.phaseElapsed))))s"
                    : store.selectedRitual.cadenceLabel,
                isRunning: controller.isRunning,
                phaseProgress: controller.phaseProgress,
                cycleCount: controller.completedCycles,
                world: store.selectedWorld
            )

            if controller.isRunning {
                Text("Cycle \(controller.completedCycles + 1) · \(controller.activeRitual.name)")
                    .font(BrinthTheme.sans(13, weight: .medium))
                    .foregroundStyle(BrinthTheme.inkSecondary)
                    .padding(.top, 4)
            } else {
                Text(store.selectedRitual.tagline)
                    .font(BrinthTheme.sans(14, weight: .regular))
                    .foregroundStyle(BrinthTheme.inkSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
                    .padding(.top, 4)
            }

            Spacer(minLength: 12)

            // Controls (hidden cleanly during active session)
            if !controller.isRunning {
                VStack(spacing: 14) {
                    // Ritual selector
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(BreathRitual.all) { ritual in
                                let isSelected = store.selectedRitualID == ritual.id
                                Button {
                                    controller.haptics.playSelection()
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                        store.selectedRitualID = ritual.id
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(ritual.name)
                                            .font(BrinthTheme.sans(14, weight: .semibold))
                                            .foregroundStyle(isSelected ? BrinthTheme.inkPrimary : BrinthTheme.inkSecondary)
                                        Text(ritual.cadenceLabel)
                                            .font(BrinthTheme.sans(11, weight: .medium))
                                            .foregroundStyle(isSelected ? store.selectedWorld.accentColor : BrinthTheme.inkTertiary)
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                    .glassCard(
                                        cornerRadius: 18,
                                        tint: isSelected ? store.selectedWorld.accentColor : .clear,
                                        strokeOpacity: isSelected ? 0.45 : 0.16
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 24)
                    }

                    // Duration selector
                    HStack(spacing: 8) {
                        ForEach(minuteOptions, id: \.self) { mins in
                            let selected = store.sessionMinutes == mins
                            Button {
                                controller.haptics.playSelection()
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    store.sessionMinutes = mins
                                }
                            } label: {
                                Text("\(mins)m")
                                    .font(BrinthTheme.sans(13, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? BrinthTheme.inkPrimary : BrinthTheme.inkSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .glassCard(
                                        cornerRadius: 14,
                                        tint: selected ? store.selectedWorld.accentColor : .clear,
                                        strokeOpacity: selected ? 0.42 : 0.14
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 24)
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            // Primary action button
            Button {
                toggleSession()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: controller.isRunning ? "stop.fill" : "play.fill")
                        .font(.system(size: 13, weight: .semibold))
                    Text(controller.isRunning ? "End Session" : "Begin Ritual")
                        .font(BrinthTheme.sans(16, weight: .semibold))
                }
                .foregroundStyle(Color(red: 0.04, green: 0.07, blue: 0.09))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background {
                    Capsule(style: .continuous)
                        .fill(store.selectedWorld.accentColor.opacity(controller.isRunning ? 0.85 : 0.94))
                        .shadow(color: store.selectedWorld.accentColor.opacity(0.32), radius: 18, x: 0, y: 6)
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 24)
            .padding(.top, 18)
            .padding(.bottom, controller.isRunning ? 34 : 96)
        }
    }

    private func toggleSession() {
        if controller.isRunning {
            controller.stop(
                worldID: store.selectedWorld.rawValue,
                soundscapeID: store.selectedSoundscape.rawValue
            )
        } else {
            controller.start(
                ritual: store.selectedRitual,
                minutes: store.sessionMinutes,
                soundscape: store.selectedSoundscape,
                hapticsEnabled: store.hapticsEnabled
            )
        }
    }

    private func formatTime(_ totalSeconds: Int) -> String {
        let m = totalSeconds / 60
        let s = totalSeconds % 60
        return String(format: "%d:%02d", m, s)
    }
}
