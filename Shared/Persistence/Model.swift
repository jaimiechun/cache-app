import CoreData
import RainCheckKit

// The Core Data model is defined in code (no .xcdatamodeld) so it can be
// reviewed in diffs and shared verbatim between the app and the share
// extension. CloudKit mirroring requires optional attributes with defaults,
// inverse relationships, and no unique constraints — all honored below.

@objc(CDCircle)
public final class CDCircle: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var emoji: String?
    @NSManaged public var createdAt: Date?
    @NSManaged public var plans: Set<CDPlan>?
    @NSManaged public var people: Set<CDPerson>?

    public var displayName: String { name ?? "Untitled list" }
    public var displayEmoji: String { emoji ?? "💛" }
    public var sortedPlans: [CDPlan] {
        (plans ?? []).sorted { ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) }
    }
    public var openPlans: [CDPlan] { sortedPlans.filter { !$0.isDone } }
    public var donePlans: [CDPlan] {
        sortedPlans.filter(\.isDone)
            .sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }
}

@objc(CDPerson)
public final class CDPerson: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var createdAt: Date?
    @NSManaged public var circles: Set<CDCircle>?

    public var displayName: String { name ?? "Someone" }
    public var initials: String {
        displayName.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined()
    }
}

@objc(CDPlan)
public final class CDPlan: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID?
    @NSManaged public var title: String?
    @NSManaged public var note: String?
    @NSManaged public var categoryRaw: String?
    @NSManaged public var sourceText: String?
    @NSManaged public var sourceApp: String?
    @NSManaged public var urlString: String?
    @NSManaged public var isDone: Bool
    @NSManaged public var createdAt: Date?
    @NSManaged public var completedAt: Date?
    @NSManaged public var circle: CDCircle?

    public var displayTitle: String { title ?? "Untitled plan" }
    public var category: PlanCategory {
        get { PlanCategory(rawValue: categoryRaw ?? "") ?? .other }
        set { categoryRaw = newValue.rawValue }
    }
    public var url: URL? { urlString.flatMap(URL.init(string:)) }
}

enum RainCheckModel {
    static let shared: NSManagedObjectModel = build()

    private static func build() -> NSManagedObjectModel {
        let plan = NSEntityDescription()
        plan.name = "CDPlan"
        plan.managedObjectClassName = NSStringFromClass(CDPlan.self)

        let circle = NSEntityDescription()
        circle.name = "CDCircle"
        circle.managedObjectClassName = NSStringFromClass(CDCircle.self)

        let person = NSEntityDescription()
        person.name = "CDPerson"
        person.managedObjectClassName = NSStringFromClass(CDPerson.self)

        plan.properties = [
            attribute("id", .UUIDAttributeType),
            attribute("title", .stringAttributeType),
            attribute("note", .stringAttributeType),
            attribute("categoryRaw", .stringAttributeType),
            attribute("sourceText", .stringAttributeType),
            attribute("sourceApp", .stringAttributeType),
            attribute("urlString", .stringAttributeType),
            attribute("isDone", .booleanAttributeType, defaultValue: false),
            attribute("createdAt", .dateAttributeType),
            attribute("completedAt", .dateAttributeType),
        ]
        circle.properties = [
            attribute("id", .UUIDAttributeType),
            attribute("name", .stringAttributeType),
            attribute("emoji", .stringAttributeType),
            attribute("createdAt", .dateAttributeType),
        ]
        person.properties = [
            attribute("id", .UUIDAttributeType),
            attribute("name", .stringAttributeType),
            attribute("createdAt", .dateAttributeType),
        ]

        // circle.plans <->> plan.circle
        let circlePlans = NSRelationshipDescription()
        circlePlans.name = "plans"
        circlePlans.destinationEntity = plan
        circlePlans.minCount = 0
        circlePlans.maxCount = 0 // to-many
        circlePlans.deleteRule = .cascadeDeleteRule

        let planCircle = NSRelationshipDescription()
        planCircle.name = "circle"
        planCircle.destinationEntity = circle
        planCircle.minCount = 0
        planCircle.maxCount = 1
        planCircle.deleteRule = .nullifyDeleteRule

        circlePlans.inverseRelationship = planCircle
        planCircle.inverseRelationship = circlePlans

        // circle.people <<->> person.circles
        let circlePeople = NSRelationshipDescription()
        circlePeople.name = "people"
        circlePeople.destinationEntity = person
        circlePeople.minCount = 0
        circlePeople.maxCount = 0
        circlePeople.deleteRule = .nullifyDeleteRule

        let personCircles = NSRelationshipDescription()
        personCircles.name = "circles"
        personCircles.destinationEntity = circle
        personCircles.minCount = 0
        personCircles.maxCount = 0
        personCircles.deleteRule = .nullifyDeleteRule

        circlePeople.inverseRelationship = personCircles
        personCircles.inverseRelationship = circlePeople

        plan.properties.append(planCircle)
        circle.properties.append(contentsOf: [circlePlans, circlePeople])
        person.properties.append(personCircles)

        let model = NSManagedObjectModel()
        model.entities = [plan, circle, person]
        return model
    }

    private static func attribute(_ name: String,
                                  _ type: NSAttributeType,
                                  defaultValue: Any? = nil) -> NSAttributeDescription {
        let attr = NSAttributeDescription()
        attr.name = name
        attr.attributeType = type
        attr.isOptional = true
        attr.defaultValue = defaultValue
        return attr
    }
}
