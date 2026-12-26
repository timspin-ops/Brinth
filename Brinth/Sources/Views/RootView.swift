import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: SanctuaryStore
    @StateObject private var breathController = BreathSessionController()
    @State private var selectedTab: BrinthTab = .breathe
    @State private var pendingEntry: JournalEntry?

    var body: some View {
        ZStack(alignment: .bottom) {
            WorldBackdrop(world: store.selectedWorld)
                .ignoresSafeArea()

            Group {
                switch selectedTab {
                case .breathe:
                    BreatheView(controller: breathController)
                case .stillness:
                    StillnessTimerView()
                case .worlds:
                    WorldsPickerView { newSoundscape in
                        breathController.updateWorldAndSoundscape(
                            soundscape: newSoundscape,
                            swellEnabled: store.volumeSwellEnabled
                        )
                    }
                case .journal:
                    JournalView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if !breathController.isRunning {
                FloatingDock(
                    selectedTab: $selectedTab,
                    accentColor: store.selectedWorld.accentColor
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onChange(of: breathController.completedEntry) { _, newValue in
            guard let raw = newValue else { return }
            let enriched = JournalEntry(
                id: raw.id,
                date: raw.date,
                ritualName: raw.ritualName,
                worldID: store.selectedWorld.rawValue,
                soundscapeID: store.selectedSoundscape.rawValue,
                durationSeconds: raw.durationSeconds,
                cyclesCompleted: raw.cyclesCompleted
            )
            pendingEntry = enriched
        }
        .sheet(item: $pendingEntry) { entry in
            ReflectionSheet(entry: entry, world: store.selectedWorld) { saved in
                store.addEntry(saved)
                breathController.completedEntry = nil
            } onDismissWithoutSaving: {
                breathController.completedEntry = nil
            }
            .presentationDetents([.large])
            .presentationCornerRadius(32)
        }
        .animation(.easeInOut(duration: 0.45), value: breathController.isRunning)
    }
}

struct WorldBackdrop: View {
    let world: SanctuaryWorld

    var body: some View {
        ZStack {
            world.fallbackGradient

            if let assetName = world.assetName {
                Image(assetName)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity)
                    .id(world.id)
            } else {
                // Soft ambient aurora orbs for fresh centered procedural themes
                GeometryReader { geo in
                    ZStack {
                        Circle()
                            .fill(world.accentColor.opacity(0.24))
                            .frame(width: geo.size.width * 1.15)
                            .blur(radius: 90)
                            .offset(x: -geo.size.width * 0.25, y: -geo.size.height * 0.22)

                        Circle()
                            .fill(world.secondaryGlow.opacity(0.32))
                            .frame(width: geo.size.width * 1.25)
                            .blur(radius: 100)
                            .offset(x: geo.size.width * 0.28, y: geo.size.height * 0.18)
                    }
                }
            }

            LinearGradient(
                colors: [world.scrimTop, world.scrimTop.opacity(0.35), world.scrimBottom],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .animation(.easeInOut(duration: 0.70), value: world)
    }
}
