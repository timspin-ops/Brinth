import SwiftUI
import UIKit

final class BrinthAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        // Keep iPhone strictly locked to Portrait while satisfying App Store Connect 90474
        return .portrait
    }
}

@main
struct BrinthApp: App {
    @UIApplicationDelegateAdaptor(BrinthAppDelegate.self) private var appDelegate
    @StateObject private var store = SanctuaryStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
