import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: SanctuaryStore
    @StateObject private var breathController = BreathSessionController()
    @State private var selectedTab: BrinthTab = .breathe
    @State private var pendingEntry: JournalEntry?

    var body: some View {
        ZStack(alignment: .bottom) {
            // Full-bleed Nano Banana Sanctuary World backdrop
            WorldBackdrop(world: store.selectedWorld)
                .ignoresSafeArea()

            // Main content
            Group {
                switch selectedTab {
                case .breathe:
                    BreatheView(controller: breathController)
                case .stillness:
                    StillnessTimerView()
                case .worlds:
                    WorldsPickerView { newSoundscape in
                        breathController.updateWorldAndSoundscape(soundscape: newSoundscape)
                    }
                case .journal:
                    JournalView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Hide floating dock while actively breathing for pure immersion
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

            Image(world.assetName)
                .resizable()
                .scaledToFill()
                .transition(.opacity)
                .id(world.id)

            LinearGradient(
                colors: [world.scrimTop, world.scrimTop.opacity(0.6), world.scrimBottom],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .animation(.easeInOut(duration: 0.75), value: world)
    }
}
