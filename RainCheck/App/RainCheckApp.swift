import SwiftUI
import CoreData
import CloudKit

@main
struct RainCheckApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    private let persistence = PersistenceController.shared

    init() {
        SampleData.seedIfNeeded(in: persistence)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.managedObjectContext, persistence.viewContext)
                .tint(Theme.coral)
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

/// Accepts CKShare invitations — this is what makes "join Maya's list" work
/// when the user taps an iMessage invite link.
final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(_ windowScene: UIWindowScene,
                     userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
        let persistence = PersistenceController.shared
        guard let sharedStore = persistence.sharedStore else { return }
        persistence.container.acceptShareInvitations(from: [metadata], into: sharedStore) { _, error in
            if let error {
                // Non-fatal: the share simply won't appear; CloudKit retries on next launch.
                print("Failed to accept share: \(error)")
            }
        }
    }
}
