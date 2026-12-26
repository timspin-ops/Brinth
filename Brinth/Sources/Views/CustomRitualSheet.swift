import SwiftUI

struct CustomRitualSheet: View {
    @Environment(\.dismiss) private var dismiss
    let world: SanctuaryWorld
    let onCreate: (BreathRitual) -> Void

    @State private var name: String = ""
    @State private var inhale: Double = 4
    @State private var hold: Double = 4
    @State private var exhale: Double = 6
    @State private var rest: Double = 2

    var body: some View {
        ZStack {
            WorldBackdrop(world: world)
                .ignoresSafeArea()

            VStack(spacing: 22) {
                Capsule()
                    .fill(Color.white.opacity(0.28))
                    .frame(width: 40, height: 4)
                    .padding(.top, 12)

                VStack(spacing: 4) {
                    Text("Custom Pattern")
                        .font(BrinthTheme.serif(28, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                    Text("Shape your own breath cadence")
                        .font(BrinthTheme.sans(13, weight: .medium))
                        .foregroundStyle(BrinthTheme.inkSecondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Name")
                        .font(BrinthTheme.sans(11, weight: .semibold))
                        .tracking(1.0)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)
                    TextField("Evening Reset", text: $name)
                        .font(BrinthTheme.serif(18, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                        .padding(14)
                        .glassCard(cornerRadius: 16)
                }
                .padding(.horizontal, 24)

                VStack(spacing: 14) {
                    phaseSlider(title: "Inhale", value: $inhale, range: 1...12)
                    phaseSlider(title: "Hold", value: $hold, range: 0...12)
                    phaseSlider(title: "Exhale", value: $exhale, range: 1...12)
                    phaseSlider(title: "Rest", value: $rest, range: 0...12)
                }
                .padding(18)
                .glassCard(cornerRadius: 22)
                .padding(.horizontal, 24)

                Spacer()

                HStack(spacing: 12) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .font(BrinthTheme.sans(15, weight: .medium))
                    .foregroundStyle(BrinthTheme.inkSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .glassCard(cornerRadius: 24)

                    Button {
                        let ritual = BreathRitual.makeCustom(
                            name: name,
                            inhale: inhale,
                            hold: hold,
                            exhale: exhale,
                            rest: rest
                        )
                        onCreate(ritual)
                        dismiss()
                    } label: {
                        Text("Save Pattern")
                            .font(BrinthTheme.sans(15, weight: .semibold))
                            .foregroundStyle(Color(red: 0.04, green: 0.07, blue: 0.09))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(world.accentColor, in: Capsule())
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 24)
                .padding(.bottom, 26)
            }
        }
    }

    private func phaseSlider(title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(title)
                    .font(BrinthTheme.sans(14, weight: .semibold))
                    .foregroundStyle(BrinthTheme.inkPrimary)
                Spacer()
                Text(value.wrappedValue == 0 ? "Skip" : "\(Int(value.wrappedValue))s")
                    .font(BrinthTheme.sans(14, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(world.accentColor)
            }
            Slider(value: value, in: range, step: 1)
                .tint(world.accentColor)
        }
    }
}
