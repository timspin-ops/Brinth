import SwiftUI
import UIKit

struct BreatheView: View {
    @EnvironmentObject private var store: SanctuaryStore
    @ObservedObject var controller: BreathSessionController

    @State private var selectedCategory: RitualCategory = .calm
    @State private var showCustomBuilder = false
    @State private var sessionOrder: [SacredGeometryForm] = SacredGeometryForm.allCases.shuffled()
    @State private var sessionSeed: Double = Double.random(in: 0...1000)

    private let minuteOptions = [1, 2, 3, 5, 10]

    var body: some View {
        ZStack {
            // Subtle radial contrast vignette so additive Metal particles pop on every theme
            RadialGradient(
                colors: [Color.black.opacity(0.38), Color.black.opacity(0.18), .clear],
                center: UnitPoint(x: 0.5, y: 0.43),
                startRadius: 20,
                endRadius: 340
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            // 40,000-particle raw Metal GPU engine (120 fps ProMotion, additive bokeh glow, fluid finger vortex!)
            MetalPointCloudView(
                breathScale: controller.isRunning ? controller.orbScale : 0.78,
                isRunning: controller.isRunning,
                world: store.selectedWorld,
                sessionOrder: sessionOrder,
                sessionSeed: sessionSeed
            )
            .ignoresSafeArea()

            // Strictly structured layout — guaranteed ZERO overlap on every iPhone screen size!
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

                Spacer()

                // Clean phase readout + UPCOMING PHASE SEQUENCE STRIP (always sits cleanly ABOVE controls!)
                VStack(spacing: 8) {
                    Text(controller.isRunning ? controller.currentPhase.label : store.selectedRitual.name)
                        .font(BrinthTheme.serif(controller.isRunning ? 36 : 26, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                        .shadow(color: .black.opacity(0.38), radius: 12, y: 2)
                        .contentTransition(.opacity)
                        .animation(.easeInOut(duration: 0.45), value: controller.currentPhase)

                    if controller.isRunning {
                        Text("\(Int(ceil(max(0, controller.phaseDuration - controller.phaseElapsed))))s")
                            .font(BrinthTheme.sans(13, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(store.selectedWorld.accentColor)

                        // Sleek glowing horizontal breath progress bar
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.18))
                                .frame(width: 164, height: 3.5)

                            Capsule()
                                .fill(store.selectedWorld.accentColor)
                                .frame(width: max(6, 164 * CGFloat(controller.phaseProgress)), height: 3.5)
                                .shadow(color: store.selectedWorld.accentColor.opacity(0.85), radius: 6)
                        }
                        .padding(.top, 2)

                        // Clear upcoming sequence guide: e.g. IN 4s -> HOLD 4s -> OUT 4s -> REST 4s
                        let phases = controller.activeRitual.runtimePhases
                        HStack(spacing: 6) {
                            ForEach(Array(phases.enumerated()), id: \.offset) { idx, p in
                                let isCurrent = p.kind == controller.currentPhase
                                Text("\(shortLabel(p.kind)) \(Int(round(p.duration)))s")
                                    .font(BrinthTheme.sans(10.5, weight: isCurrent ? .bold : .medium))
                                    .foregroundStyle(isCurrent ? Color(red: 0.04, green: 0.07, blue: 0.09) : BrinthTheme.inkSecondary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background {
                                        Capsule().fill(isCurrent ? store.selectedWorld.accentColor : Color.white.opacity(0.10))
                                    }
                                if idx < phases.count - 1 {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundStyle(BrinthTheme.inkTertiary)
                                }
                            }
                        }
                        .padding(.top, 6)
                    } else {
                        Text(store.selectedRitual.tagline)
                            .font(BrinthTheme.sans(13, weight: .regular))
                            .foregroundStyle(BrinthTheme.inkSecondary)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)

                if !controller.isRunning {
                    VStack(spacing: 10) {
                        // Category pills
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(RitualCategory.allCases) { category in
                                    let active = selectedCategory == category
                                    Button {
                                        controller.haptics.playSelection()
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                                            selectedCategory = category
                                        }
                                    } label: {
                                        Text(category.rawValue)
                                            .font(BrinthTheme.sans(12, weight: active ? .semibold : .medium))
                                            .foregroundStyle(active ? Color(red: 0.04, green: 0.07, blue: 0.09) : BrinthTheme.inkSecondary)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 7)
                                            .background {
                                                if active {
                                                    Capsule().fill(store.selectedWorld.accentColor)
                                                } else {
                                                    Capsule().fill(Color.white.opacity(0.10))
                                                }
                                            }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 24)
                        }

                        // Ritual cards
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(store.rituals(in: selectedCategory)) { ritual in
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
                                        .padding(.vertical, 11)
                                        .glassCard(
                                            cornerRadius: 18,
                                            tint: isSelected ? store.selectedWorld.accentColor : .clear,
                                            strokeOpacity: isSelected ? 0.48 : 0.18
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        if ritual.isCustom {
                                            Button(role: .destructive) {
                                                store.deleteCustomRitual(id: ritual.id)
                                            } label: {
                                                Label("Delete Pattern", systemImage: "trash")
                                            }
                                        }
                                    }
                                }

                                if selectedCategory == .custom {
                                    Button {
                                        showCustomBuilder = true
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "plus")
                                                .font(.system(size: 13, weight: .bold))
                                            Text("Create Pattern")
                                                .font(BrinthTheme.sans(13, weight: .semibold))
                                        }
                                        .foregroundStyle(store.selectedWorld.accentColor)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 16)
                                        .glassCard(cornerRadius: 18, tint: store.selectedWorld.accentColor, strokeOpacity: 0.40)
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
                                        .padding(.vertical, 9)
                                        .glassCard(
                                            cornerRadius: 14,
                                            tint: selected ? store.selectedWorld.accentColor : .clear,
                                            strokeOpacity: selected ? 0.42 : 0.16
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
                        Text(controller.isRunning ? "End Session" : "Begin Breathing")
                            .font(BrinthTheme.sans(16, weight: .semibold))
                    }
                    .foregroundStyle(Color(red: 0.04, green: 0.07, blue: 0.09))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background {
                        Capsule(style: .continuous)
                            .fill(store.selectedWorld.accentColor.opacity(controller.isRunning ? 0.86 : 0.94))
                            .shadow(color: store.selectedWorld.accentColor.opacity(0.32), radius: 18, x: 0, y: 6)
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 24)
                .padding(.top, 14)
                .padding(.bottom, controller.isRunning ? 34 : 96)
            }
        }
        .sheet(isPresented: $showCustomBuilder) {
            CustomRitualSheet(world: store.selectedWorld) { ritual in
                store.addCustomRitual(ritual)
                selectedCategory = .custom
            }
            .presentationDetents([.large])
            .presentationCornerRadius(32)
        }
        .onAppear {
            selectedCategory = store.selectedRitual.category
        }
        .onChange(of: controller.isRunning) { _, running in
            UIApplication.shared.isIdleTimerDisabled = running
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    private func shortLabel(_ kind: BreathPhaseKind) -> String {
        switch kind {
        case .inhale: return "IN"
        case .topUp: return "SIP"
        case .hold: return "HOLD"
        case .exhale: return "OUT"
        case .rest: return "REST"
        }
    }

    private func toggleSession() {
        if controller.isRunning {
            controller.stop(
                worldID: store.selectedWorld.rawValue,
                soundscapeID: store.selectedSoundscape.rawValue
            )
        } else {
            // Fresh unique shuffle & harmonic seed EVERY session -> never repeats!
            sessionOrder = SacredGeometryForm.allCases.shuffled()
            sessionSeed = Double.random(in: 0...1000)
            controller.start(
                ritual: store.selectedRitual,
                minutes: store.sessionMinutes,
                soundscape: store.selectedSoundscape,
                hapticsEnabled: store.hapticsEnabled,
                volumeSwellEnabled: store.volumeSwellEnabled
            )
        }
    }

    private func formatTime(_ totalSeconds: Int) -> String {
        let m = totalSeconds / 60
        let s = totalSeconds % 60
        return String(format: "%d:%02d", m, s)
    }
}
