import SwiftUI
import UIKit

/// Pre-decoded in-memory cache so switching between all 6 Nano Banana themes is 100% instant (zero UI freeze!).
@MainActor
final class WorldImageCache: ObservableObject {
    static let shared = WorldImageCache()
    @Published private(set) var images: [SanctuaryWorld: UIImage] = [:]

    private init() {
        preloadAll()
    }

    func image(for world: SanctuaryWorld) -> UIImage? {
        images[world]
    }

    private func preloadAll() {
        for world in SanctuaryWorld.allCases {
            guard let name = world.assetName else { continue }
            Task.detached(priority: .userInitiated) {
                if let raw = UIImage(named: name) {
                    let prepared = raw.preparingForDisplay() ?? raw
                    await MainActor.run {
                        self.images[world] = prepared
                    }
                }
            }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: SanctuaryStore
    @StateObject private var breathController = BreathSessionController()
    @StateObject private var imageCache = WorldImageCache.shared
    @State private var selectedTab: BrinthTab = .breathe
    @State private var pendingEntry: JournalEntry?

    var body: some View {
        ZStack(alignment: .bottom) {
            WorldBackdrop(world: store.selectedWorld, preloadedImage: imageCache.image(for: store.selectedWorld))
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
    var preloadedImage: UIImage? = nil

    var body: some View {
        ZStack {
            world.fallbackGradient

            if let uiImage = preloadedImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity)
                    .id(world.id)
            } else if let assetName = world.assetName {
                Image(assetName)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity)
                    .id(world.id)
            }

            LinearGradient(
                colors: [world.scrimTop, world.scrimTop.opacity(0.35), world.scrimBottom],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .animation(.easeInOut(duration: 0.55), value: world)
    }
}
