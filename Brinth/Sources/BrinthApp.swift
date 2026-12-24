import SwiftUI

@main
struct BrinthApp: App {
    @StateObject private var store = SanctuaryStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
