import SwiftUI

struct WorldsPickerView: View {
    @EnvironmentObject private var store: SanctuaryStore
    var onSoundscapeChange: (Soundscape) -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sanctuary")
                        .font(BrinthTheme.serif(30, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkPrimary)
                    Text("Atmosphere, sound & touch")
                        .font(BrinthTheme.sans(12, weight: .medium))
                        .tracking(1.0)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)
                }
                .padding(.top, 16)

                // World gallery
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(SanctuaryWorld.allCases) { world in
                        let selected = store.selectedWorld == world
                        Button {
                            withAnimation(.easeInOut(duration: 0.45)) {
                                store.selectedWorld = world
                                store.selectedSoundscape = world.defaultSoundscape
                                onSoundscapeChange(world.defaultSoundscape)
                            }
                        } label: {
                            ZStack(alignment: .bottomLeading) {
                                Image(world.assetName)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(height: 186)
                                    .clipped()

                                LinearGradient(
                                    colors: [.clear, Color.black.opacity(0.68)],
                                    startPoint: .center,
                                    endPoint: .bottom
                                )

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(world.name)
                                        .font(BrinthTheme.serif(18, weight: .regular))
                                        .foregroundStyle(BrinthTheme.inkPrimary)
                                    Text(world.subtitle)
                                        .font(BrinthTheme.sans(11, weight: .regular))
                                        .foregroundStyle(BrinthTheme.inkSecondary)
                                        .lineLimit(1)
                                }
                                .padding(14)

                                if selected {
                                    VStack {
                                        HStack {
                                            Spacer()
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 18))
                                                .foregroundStyle(world.accentColor)
                                                .padding(12)
                                        }
                                        Spacer()
                                    }
                                }
                            }
                            .frame(height: 186)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .strokeBorder(
                                        selected ? world.accentColor.opacity(0.85) : Color.white.opacity(0.20),
                                        lineWidth: selected ? 1.8 : 0.8
                                    )
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Soundscape picker
                VStack(alignment: .leading, spacing: 12) {
                    Text("Procedural Soundscape")
                        .font(BrinthTheme.sans(13, weight: .semibold))
                        .tracking(0.8)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)

                    VStack(spacing: 10) {
                        ForEach(Soundscape.allCases) { sound in
                            let selected = store.selectedSoundscape == sound
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                                    store.selectedSoundscape = sound
                                    onSoundscapeChange(sound)
                                }
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: sound.systemImage)
                                        .font(.system(size: 18, weight: .regular))
                                        .foregroundStyle(selected ? store.selectedWorld.accentColor : BrinthTheme.inkSecondary)
                                        .frame(width: 28)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(sound.name)
                                            .font(BrinthTheme.sans(15, weight: .semibold))
                                            .foregroundStyle(BrinthTheme.inkPrimary)
                                        Text(sound.description)
                                            .font(BrinthTheme.sans(12, weight: .regular))
                                            .foregroundStyle(BrinthTheme.inkSecondary)
                                    }

                                    Spacer()

                                    if selected {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(store.selectedWorld.accentColor)
                                    }
                                }
                                .padding(16)
                                .glassCard(
                                    cornerRadius: 20,
                                    tint: selected ? store.selectedWorld.accentColor : .clear,
                                    strokeOpacity: selected ? 0.44 : 0.16
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Haptics toggle
                Toggle(isOn: $store.hapticsEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Breath Haptics")
                            .font(BrinthTheme.sans(15, weight: .semibold))
                            .foregroundStyle(BrinthTheme.inkPrimary)
                        Text("Gentle pulses you can feel with eyes closed")
                            .font(BrinthTheme.sans(12, weight: .regular))
                            .foregroundStyle(BrinthTheme.inkSecondary)
                    }
                }
                .tint(store.selectedWorld.accentColor)
                .padding(16)
                .glassCard(cornerRadius: 20)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 108)
        }
    }
}
