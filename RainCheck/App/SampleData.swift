import Foundation
import RainCheckKit

/// Seeds demo content on first launch so the simulator build feels alive.
/// Runs the real parser over real-looking messages — doubling as an in-app
/// showcase of what capture produces.
enum SampleData {
    static func seedIfNeeded(in persistence: PersistenceController) {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: "didSeedSampleData") else { return }
        defaults.set(true, forKey: "didSeedSampleData")

        let parser = PlanParser()
        let context = persistence.viewContext

        let maya = persistence.addCircle(name: "With Maya", emoji: "🍜")
        let family = persistence.addCircle(name: "Mom & Dad", emoji: "💛")

        let mayaMessages = [
            "we should totally try that new ramen place on 5th",
            "omg we HAVE to watch Past Lives",
            "wanna go hiking at Bear Mountain this fall?",
            "let's book flights to Tokyo!!",
        ]
        let familyMessages = [
            "let's go to the Renaissance faire next month!!",
            "have you read Tomorrow, and Tomorrow, and Tomorrow?",
        ]

        for message in mayaMessages {
            if let parsed = parser.parse(message) {
                persistence.addPlan(from: parsed, to: maya, sourceApp: "Messages")
            }
        }
        for message in familyMessages {
            if let parsed = parser.parse(message) {
                persistence.addPlan(from: parsed, to: family, sourceApp: "Messages")
            }
        }

        // One memory so the "Memories" section shows on first run.
        if let parsed = parser.parse("down to get coffee at that new matcha place?") {
            let done = persistence.addPlan(from: parsed, to: maya, sourceApp: "Instagram")
            done.isDone = true
            done.completedAt = Calendar.current.date(byAdding: .day, value: -12, to: .now)
        }

        let person = CDPerson(context: context)
        person.id = UUID()
        person.name = "Maya"
        person.createdAt = .now
        person.circles = [maya]

        persistence.save()
    }
}
