import SwiftUI
import UIKit

struct StillnessTimerView: View {
    @EnvironmentObject private var store: SanctuaryStore
    @State private var selectedMinutes = 10
    @State private var isRunning = false
    @State private var remainingSeconds = 600
    @State private var timer: Timer?
    @State private var audio = AmbientAudioEngine()
    @State private var showVisualizer = true
    @State private var showTimeOverlay = true
    @State private var peekWorkItem: DispatchWorkItem?
    @State private var sessionOrder: [SacredGeometryForm] = SacredGeometryForm.allCases.shuffled()
    @State private var sessionSeed: Double = Double.random(in: 0...1000)

    private let options = [1, 3, 5, 10, 15, 20, 30, 45, 60]

    var progress: Double {
        let total = Double(selectedMinutes * 60)
        guard total > 0 else { return 0 }
        return 1.0 - (Double(remainingSeconds) / total)
    }

    private var timerVisible: Bool {
        !isRunning || !showVisualizer || showTimeOverlay
    }

    var body: some View {
        ZStack {
            if showVisualizer {
                RadialGradient(
                    colors: [Color.black.opacity(0.34), Color.black.opacity(0.14), .clear],
                    center: UnitPoint(x: 0.5, y: 0.45),
                    startRadius: 20,
                    endRadius: 340
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)

                MetalPointCloudView(
                    breathScale: isRunning ? 0.86 : 0.76,
                    isRunning: false,
                    world: store.selectedWorld,
                    sessionOrder: sessionOrder,
                    sessionSeed: sessionSeed
                )
                .ignoresSafeArea()
                .onTapGesture {
                    if isRunning {
                        flashCountdown(duration: 3.5)
                    }
                }
            }

            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Stillness")
                            .font(BrinthTheme.serif(30, weight: .regular))
                            .foregroundStyle(BrinthTheme.inkPrimary)
                        Text(isRunning && showVisualizer ? "Tap to peek time" : "Unstructured quiet time")
                            .font(BrinthTheme.sans(12, weight: .medium))
                            .tracking(1.0)
                            .textCase(.uppercase)
                            .foregroundStyle(BrinthTheme.inkSecondary)
                    }
                    Spacer()

                    Button {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            showVisualizer.toggle()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: showVisualizer ? "sparkles" : "circle.dashed")
                                .font(.system(size: 12, weight: .semibold))
                            Text(showVisualizer ? "Visual" : "Minimal")
                                .font(BrinthTheme.sans(11.5, weight: .semibold))
                        }
                        .foregroundStyle(showVisualizer ? store.selectedWorld.accentColor : BrinthTheme.inkSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .glassCard(cornerRadius: 16, tint: showVisualizer ? store.selectedWorld.accentColor : .clear, strokeOpacity: 0.32)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)

                Spacer()

                // Fades completely away while meditating in Visual mode,
                // then gently morphs in every minute for 4.5s (or on tap)!
                if showVisualizer && isRunning {
                    VStack(spacing: 6) {
                        Text(formatTime(remainingSeconds))
                            .font(BrinthTheme.serif(64, weight: .light))
                            .monospacedDigit()
                            .foregroundStyle(Color.white.opacity(0.92))
                            .shadow(color: store.selectedWorld.accentColor.opacity(0.45), radius: 22)

                        Text(store.selectedSoundscape.name)
                            .font(BrinthTheme.sans(11, weight: .medium))
                            .tracking(1.4)
                            .textCase(.uppercase)
                            .foregroundStyle(BrinthTheme.inkSecondary)
                    }
                    .opacity(timerVisible ? 1.0 : 0.0)
                    .scaleEffect(timerVisible ? 1.0 : 0.90)
                    .blur(radius: timerVisible ? 0.0 : 12.0)
                    .animation(.easeInOut(duration: 1.4), value: timerVisible)
                    .allowsHitTesting(false)
                } else {
                    ZStack {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 2)
                            .frame(width: 240, height: 240)

                        Circle()
                            .trim(from: 0, to: isRunning ? progress : 1.0)
                            .stroke(
                                store.selectedWorld.accentColor.opacity(isRunning ? 0.85 : 0.28),
                                style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 240, height: 240)
                            .animation(.linear(duration: 0.4), value: progress)

                        VStack(spacing: 8) {
                            Text(formatTime(isRunning ? remainingSeconds : selectedMinutes * 60))
                                .font(BrinthTheme.serif(52, weight: .light))
                                .monospacedDigit()
                                .foregroundStyle(BrinthTheme.inkPrimary)

                            HStack(spacing: 6) {
                                Image(systemName: store.selectedSoundscape.systemImage)
                                    .font(.system(size: 12))
                                Text(store.selectedSoundscape.name)
                                    .font(BrinthTheme.sans(12, weight: .medium))
                            }
                            .foregroundStyle(BrinthTheme.inkSecondary)
                        }
                    }
                    .glassCard(cornerRadius: 140, tint: store.selectedWorld.accentColor, strokeOpacity: showVisualizer ? 0.08 : 0.18)
                }

                Spacer()

                if !isRunning {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(options, id: \.self) { mins in
                                let selected = selectedMinutes == mins
                                Button {
                                    selectedMinutes = mins
                                    remainingSeconds = mins * 60
                                } label: {
                                    Text("\(mins)m")
                                        .font(BrinthTheme.sans(14, weight: selected ? .semibold : .medium))
                                        .foregroundStyle(selected ? BrinthTheme.inkPrimary : BrinthTheme.inkSecondary)
                                        .padding(.horizontal, 18)
                                        .padding(.vertical, 12)
                                        .glassCard(
                                            cornerRadius: 16,
                                            tint: selected ? store.selectedWorld.accentColor : .clear,
                                            strokeOpacity: selected ? 0.45 : 0.16
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    .padding(.bottom, 16)
                }

                Button {
                    toggleTimer()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: isRunning ? "stop.fill" : "play.fill")
                            .font(.system(size: 13, weight: .semibold))
                        Text(isRunning ? "End Quiet Time" : "Begin Stillness")
                            .font(BrinthTheme.sans(16, weight: .semibold))
                    }
                    .foregroundStyle(Color(red: 0.04, green: 0.07, blue: 0.09))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background {
                        Capsule(style: .continuous)
                            .fill(store.selectedWorld.accentColor.opacity(0.92))
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 24)
                .padding(.bottom, 96)
            }
        }
        .onChange(of: isRunning) { _, running in
            UIApplication.shared.isIdleTimerDisabled = running
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            peekWorkItem?.cancel()
            if isRunning {
                stopTimer(save: false)
            }
        }
    }

    private func flashCountdown(duration: Double) {
        peekWorkItem?.cancel()
        withAnimation(.easeInOut(duration: 1.1)) {
            showTimeOverlay = true
        }
        let item = DispatchWorkItem {
            withAnimation(.easeInOut(duration: 1.4)) {
                showTimeOverlay = false
            }
        }
        peekWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: item)
    }

    private func toggleTimer() {
        if isRunning {
            stopTimer(save: true)
        } else {
            sessionOrder = SacredGeometryForm.allCases.shuffled()
            sessionSeed = Double.random(in: 0...1000)
            remainingSeconds = selectedMinutes * 60
            isRunning = true
            flashCountdown(duration: 3.5)
            audio.setSoundscape(store.selectedSoundscape, swellEnabled: false)
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                Task { @MainActor in
                    if remainingSeconds > 1 {
                        remainingSeconds -= 1
                        // Gently reveal countdown every minute mark for 4.5s!
                        if remainingSeconds % 60 == 0 || remainingSeconds == 10 {
                            flashCountdown(duration: 4.5)
                        }
                    } else {
                        remainingSeconds = 0
                        stopTimer(save: true)
                    }
                }
            }
        }
    }

    private func stopTimer(save: Bool) {
        timer?.invalidate()
        timer = nil
        peekWorkItem?.cancel()
        showTimeOverlay = true
        let elapsed = (selectedMinutes * 60) - remainingSeconds
        isRunning = false
        audio.pauseEngine()
        if save && elapsed >= 15 {
            store.addEntry(JournalEntry(
                ritualName: "Stillness Timer",
                worldID: store.selectedWorld.rawValue,
                soundscapeID: store.selectedSoundscape.rawValue,
                durationSeconds: elapsed,
                cyclesCompleted: 1,
                mood: .rested
            ))
        }
    }

    private func formatTime(_ secs: Int) -> String {
        let m = secs / 60
        let s = secs % 60
        return String(format: "%d:%02d", m, s)
    }
}
