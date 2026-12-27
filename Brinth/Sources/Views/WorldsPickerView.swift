import SwiftUI

struct WorldsPickerView: View {
    @EnvironmentObject private var store: SanctuaryStore
    @StateObject private var imageCache = WorldImageCache.shared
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
                    Text("Themes, Auralite audio & feel")
                        .font(BrinthTheme.sans(12, weight: .medium))
                        .tracking(1.0)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)
                }
                .padding(.top, 16)

                // 6 Balanced, Crisp Themes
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
                                world.fallbackGradient

                                if let uiImage = imageCache.image(for: world) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(height: 142)
                                        .clipped()
                                } else if let assetName = world.assetName {
                                    Image(assetName)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(height: 142)
                                        .clipped()
                                }

                                LinearGradient(
                                    colors: [.clear, Color.black.opacity(0.62)],
                                    startPoint: .center,
                                    endPoint: .bottom
                                )

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(world.name)
                                        .font(BrinthTheme.serif(17, weight: .regular))
                                        .foregroundStyle(BrinthTheme.inkPrimary)
                                    Text(world.subtitle)
                                        .font(BrinthTheme.sans(10.5, weight: .regular))
                                        .foregroundStyle(BrinthTheme.inkSecondary)
                                        .lineLimit(1)
                                }
                                .padding(12)

                                if selected {
                                    VStack {
                                        HStack {
                                            Spacer()
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 18))
                                                .foregroundStyle(world.accentColor)
                                                .padding(10)
                                        }
                                        Spacer()
                                    }
                                }
                            }
                            .frame(height: 142)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(
                                        selected ? world.accentColor.opacity(0.88) : Color.white.opacity(0.20),
                                        lineWidth: selected ? 1.8 : 0.8
                                    )
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Breath Guidance Controls
                VStack(spacing: 12) {
                    Toggle(isOn: $store.volumeSwellEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Breath Volume Swell")
                                .font(BrinthTheme.sans(15, weight: .semibold))
                                .foregroundStyle(BrinthTheme.inkPrimary)
                            Text("Sound swells up on inhale and fades gently on exhale")
                                .font(BrinthTheme.sans(12, weight: .regular))
                                .foregroundStyle(BrinthTheme.inkSecondary)
                        }
                    }
                    .tint(store.selectedWorld.accentColor)

                    Divider().overlay(Color.white.opacity(0.12))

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
                }
                .padding(16)
                .glassCard(cornerRadius: 20)

                // Soundscapes grouped by Nature / Ambient / Quiet
                ForEach(SoundscapeCategory.allCases, id: \.self) { category in
                    let items = Soundscape.allCases.filter { $0.category == category }
                    VStack(alignment: .leading, spacing: 10) {
                        Text(category.rawValue)
                            .font(BrinthTheme.sans(12, weight: .semibold))
                            .tracking(1.0)
                            .textCase(.uppercase)
                            .foregroundStyle(BrinthTheme.inkSecondary)

                        VStack(spacing: 8) {
                            ForEach(items) { sound in
                                let selected = store.selectedSoundscape == sound
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                                        store.selectedSoundscape = sound
                                        onSoundscapeChange(sound)
                                    }
                                } label: {
                                    HStack(spacing: 14) {
                                        Image(systemName: sound.systemImage)
                                            .font(.system(size: 17, weight: .regular))
                                            .foregroundStyle(selected ? store.selectedWorld.accentColor : BrinthTheme.inkSecondary)
                                            .frame(width: 26)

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
                                    .padding(14)
                                    .glassCard(
                                        cornerRadius: 18,
                                        tint: selected ? store.selectedWorld.accentColor : .clear,
                                        strokeOpacity: selected ? 0.44 : 0.14
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // About & Wellness Disclaimer
                VStack(alignment: .leading, spacing: 6) {
                    Text("About & Wellness Note")
                        .font(BrinthTheme.sans(12, weight: .semibold))
                        .tracking(1.0)
                        .textCase(.uppercase)
                        .foregroundStyle(BrinthTheme.inkSecondary)

                    Text("Brinth is designed for relaxation and mindfulness only — it is not medical advice or a medical device. If you feel dizzy, lightheaded, or uncomfortable at any time, pause the session and breathe naturally.")
                        .font(BrinthTheme.sans(12, weight: .regular))
                        .foregroundStyle(BrinthTheme.inkSecondary)
                        .lineSpacing(3)

                    Text("For You, 100% Free Forever · Offline · No Tracking")
                        .font(BrinthTheme.sans(11, weight: .medium))
                        .foregroundStyle(store.selectedWorld.accentColor.opacity(0.9))
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .glassCard(cornerRadius: 18)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 110)
        }
    }
}
