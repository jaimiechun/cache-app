import CoreData
import RainCheckKit

/// Owns the Core Data + CloudKit stack, shared by the app and the share
/// extension via an App Group container.
///
/// Why Core Data instead of SwiftData: collaborative lists need CKShare, and
/// as of iOS 17/18 Apple only supports record sharing through
/// `NSPersistentCloudKitContainer`. SwiftData has no sharing API yet.
public final class PersistenceController {
    public static let shared = PersistenceController()
    public static let preview = PersistenceController(inMemory: true)

    public static let appGroupID = "group.com.jaimiechun.raincheck"
    public static let cloudContainerID = "iCloud.com.jaimiechun.raincheck"

    public let container: NSPersistentCloudKitContainer
    /// False when running without iCloud entitlements (e.g. simulator before
    /// signing is configured) — the app still works fully offline.
    public private(set) var cloudSyncActive = false

    public var viewContext: NSManagedObjectContext { container.viewContext }

    /// The store CloudKit shares land in; needed when accepting invitations.
    public var sharedStore: NSPersistentStore? {
        container.persistentStoreCoordinator.persistentStores.first {
            $0.url?.lastPathComponent == "shared.sqlite"
        }
    }
    public var privateStore: NSPersistentStore? {
        container.persistentStoreCoordinator.persistentStores.first {
            $0.url?.lastPathComponent == "private.sqlite"
        }
    }

    private init(inMemory: Bool = false) {
        container = NSPersistentCloudKitContainer(name: "RainCheck", managedObjectModel: RainCheckModel.shared)

        if inMemory {
            let description = NSPersistentStoreDescription(url: URL(fileURLWithPath: "/dev/null"))
            container.persistentStoreDescriptions = [description]
        } else {
            let baseURL = FileManager.default
                .containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID)
                ?? NSPersistentContainer.defaultDirectoryURL()

            // Private database: your own circles and plans.
            let privateDescription = NSPersistentStoreDescription(url: baseURL.appendingPathComponent("private.sqlite"))
            let privateOptions = NSPersistentCloudKitContainerOptions(containerIdentifier: Self.cloudContainerID)
            privateOptions.databaseScope = .private
            privateDescription.cloudKitContainerOptions = privateOptions

            // Shared database: circles other people invited you to.
            let sharedDescription = NSPersistentStoreDescription(url: baseURL.appendingPathComponent("shared.sqlite"))
            let sharedOptions = NSPersistentCloudKitContainerOptions(containerIdentifier: Self.cloudContainerID)
            sharedOptions.databaseScope = .shared
            sharedDescription.cloudKitContainerOptions = sharedOptions

            for description in [privateDescription, sharedDescription] {
                description.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
                description.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)
            }
            container.persistentStoreDescriptions = [privateDescription, sharedDescription]
        }

        var loadError: Error?
        container.loadPersistentStores { _, error in
            if let error { loadError = error }
        }

        if loadError != nil, !inMemory {
            // Most likely missing iCloud entitlements/signing. Fall back to a
            // plain local store so the app remains usable; sync turns on once
            // the entitlements are in place.
            let localURL = NSPersistentContainer.defaultDirectoryURL().appendingPathComponent("local.sqlite")
            let localDescription = NSPersistentStoreDescription(url: localURL)
            container.persistentStoreDescriptions = [localDescription]
            container.loadPersistentStores { _, error in
                if let error { fatalError("Unable to open any store: \(error)") }
            }
        } else {
            cloudSyncActive = !inMemory
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    // MARK: - Writes

    public func save() {
        let context = container.viewContext
        guard context.hasChanges else { return }
        do { try context.save() } catch {
            assertionFailure("Save failed: \(error)")
            context.rollback()
        }
    }

    @discardableResult
    public func addCircle(name: String, emoji: String, in context: NSManagedObjectContext? = nil) -> CDCircle {
        let context = context ?? viewContext
        let circle = CDCircle(context: context)
        circle.id = UUID()
        circle.name = name
        circle.emoji = emoji
        circle.createdAt = .now
        return circle
    }

    @discardableResult
    public func addPlan(from parsed: ParsedPlan,
                        to circle: CDCircle?,
                        sourceApp: String? = nil,
                        in context: NSManagedObjectContext? = nil) -> CDPlan {
        let context = context ?? viewContext
        let plan = CDPlan(context: context)
        plan.id = UUID()
        plan.title = parsed.title
        plan.category = parsed.category
        plan.sourceText = parsed.sourceText == parsed.title ? nil : parsed.sourceText
        plan.sourceApp = sourceApp
        plan.urlString = parsed.url?.absoluteString
        plan.isDone = false
        plan.createdAt = .now
        plan.circle = circle
        return plan
    }

    public func toggleDone(_ plan: CDPlan) {
        plan.isDone.toggle()
        plan.completedAt = plan.isDone ? .now : nil
        save()
    }
}
