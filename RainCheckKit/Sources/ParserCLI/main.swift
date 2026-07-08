import Foundation
import RainCheckKit

// Usage:
//   swift run raincheck-parse --selftest        run the acceptance suite
//   echo "we should try that ramen place" | swift run raincheck-parse
//   swift run raincheck-parse "let's watch Past Lives"

let parser = PlanParser()

struct Case {
    let message: String
    let category: PlanCategory?
    let titleContains: String?
    let isPlan: Bool

    init(_ message: String, _ category: PlanCategory?, titleContains: String? = nil, isPlan: Bool = true) {
        self.message = message
        self.category = category
        self.titleContains = titleContains
        self.isPlan = isPlan
    }
}

let cases: [Case] = [
    Case("we should totally try that new ramen place on 5th", .restaurant, titleContains: "ramen"),
    Case("omg we HAVE to watch Past Lives", .movie, titleContains: "Past Lives"),
    Case("let's go to the Renaissance faire next month!!", .event, titleContains: "Renaissance faire"),
    Case("have you read Tomorrow, and Tomorrow, and Tomorrow?", .book, titleContains: "Tomorrow"),
    Case("wanna go hiking at Bear Mountain this fall?", .activity, titleContains: "Bear Mountain"),
    Case("let's book flights to Tokyo!!", .travel, titleContains: "Tokyo"),
    Case("i've been dying to try the omakase at Sushi Noz", .restaurant, titleContains: "Sushi Noz"),
    Case("we need to binge season 2 of Severance", .show, titleContains: "Severance"),
    Case("you gotta listen to the new Japanese Breakfast album", .music, titleContains: "Japanese Breakfast"),
    Case("down to get coffee at that new matcha place?", .cafe, titleContains: "matcha"),
    Case("we should go camping in the Catskills sometime", .activity, titleContains: "Catskills"),
    Case("i want to see the Hockney exhibit before it closes", .event, titleContains: "Hockney"),
    Case("https://www.yelp.com/biz/lucali-brooklyn we should go", .restaurant),
    Case("have you been to that rooftop bar in Williamsburg", .place, titleContains: "rooftop"),
    Case("let's do a road trip down the coast one day", .travel, titleContains: "coast"),
    // Not plans: logistics / work talk should stay below the suggestion threshold.
    Case("we should circle back on the report tomorrow", nil, isPlan: false),
    Case("let's sync about the budget before the meeting", nil, isPlan: false),
    Case("ok sounds good", nil, isPlan: false),
]

func describe(_ plan: ParsedPlan) -> String {
    let pct = String(format: "%.0f%%", plan.confidence * 100)
    return "\(plan.category.emoji) [\(plan.category.rawValue)] \"\(plan.title)\" (confidence \(pct), trigger: \(plan.triggerPhrase ?? "-"))"
}

let args = CommandLine.arguments.dropFirst()

if args.first == "--selftest" {
    var failures = 0
    for testCase in cases {
        guard let plan = parser.parse(testCase.message) else {
            print("FAIL  no parse: \(testCase.message)")
            failures += 1
            continue
        }
        var problems: [String] = []
        let confident = plan.confidence >= PlanParser.suggestionThreshold
        if testCase.isPlan != confident {
            problems.append(testCase.isPlan
                ? "expected confident plan, got \(String(format: "%.2f", plan.confidence))"
                : "expected below threshold, got \(String(format: "%.2f", plan.confidence))")
        }
        if testCase.isPlan, let expected = testCase.category, plan.category != expected {
            problems.append("expected category .\(expected.rawValue), got .\(plan.category.rawValue)")
        }
        if testCase.isPlan, let fragment = testCase.titleContains,
           !plan.title.localizedCaseInsensitiveContains(fragment) {
            problems.append("expected title containing \"\(fragment)\", got \"\(plan.title)\"")
        }
        if problems.isEmpty {
            print("PASS  \(testCase.message)\n      → \(describe(plan))")
        } else {
            failures += 1
            print("FAIL  \(testCase.message)\n      → \(describe(plan))")
            for problem in problems { print("      ✗ \(problem)") }
        }
    }
    print("\n\(cases.count - failures)/\(cases.count) cases passed")
    exit(failures == 0 ? 0 : 1)
}

let input: String
if !args.isEmpty {
    input = args.joined(separator: " ")
} else {
    var lines: [String] = []
    while let line = readLine() { lines.append(line) }
    input = lines.joined(separator: "\n")
}

guard let plan = parser.parse(input) else {
    print("Nothing to parse.")
    exit(1)
}
print(describe(plan))
