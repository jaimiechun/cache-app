import SwiftUI
import CloudKit
import CoreData

/// Wraps UICloudSharingController: invite people to a circle via iMessage.
/// The invitee taps the link, RainCheck opens, SceneDelegate accepts the
/// share, and the circle appears in their shared database — both sides then
/// edit the same list.
struct CloudSharingSheet: View {
    @ObservedObject var circle: CDCircle
    @Environment(\.dismiss) private var dismiss

    @State private var share: CKShare?
    @State private var error: String?

    var body: some View {
        Group {
            if let share {
                CloudSharingControllerRepresentable(
                    share: share,
                    container: CKContainer(identifier: PersistenceController.cloudContainerID),
                    title: "\(circle.displayEmoji) \(circle.displayName)"
                )
                .ignoresSafeArea()
            } else if let error {
                VStack(spacing: 12) {
                    EmptyState(symbol: "icloud.slash",
                               title: "Sharing unavailable",
                               message: error)
                    Button("OK") { dismiss() }
                        .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                ProgressView("Preparing invite…")
                    .task { await prepareShare() }
            }
        }
    }

    private func prepareShare() async {
        let persistence = PersistenceController.shared
        guard persistence.cloudSyncActive else {
            error = "Sign in to iCloud (and run a signed build) to share lists."
            return
        }
        do {
            // Reuse an existing share if this circle was already shared.
            let existing = try persistence.container.fetchShares(matching: [circle.objectID])
            if let existingShare = existing[circle.objectID] {
                share = existingShare
                return
            }
            let (_, newShare, _) = try await persistence.container.share([circle], to: nil)
            newShare[CKShare.SystemFieldKey.title] = "\(circle.displayEmoji) \(circle.displayName)" as CKRecordValue
            share = newShare
        } catch {
            self.error = "Couldn't start sharing: \(error.localizedDescription)"
        }
    }
}

private struct CloudSharingControllerRepresentable: UIViewControllerRepresentable {
    let share: CKShare
    let container: CKContainer
    let title: String

    func makeUIViewController(context: Context) -> UICloudSharingController {
        let controller = UICloudSharingController(share: share, container: container)
        controller.availablePermissions = [.allowReadWrite, .allowPrivate]
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: UICloudSharingController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(title: title) }

    final class Coordinator: NSObject, UICloudSharingControllerDelegate {
        let title: String
        init(title: String) { self.title = title }

        func itemTitle(for csc: UICloudSharingController) -> String? { title }

        func cloudSharingController(_ csc: UICloudSharingController,
                                    failedToSaveShareWithError error: Error) {
            print("Share save failed: \(error)")
        }

        func cloudSharingControllerDidSaveShare(_ csc: UICloudSharingController) {}
        func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController) {}
    }
}
