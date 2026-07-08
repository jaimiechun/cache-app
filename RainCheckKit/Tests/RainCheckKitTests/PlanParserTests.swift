import XCTest
@testable import RainCheckKit

// Mirrors the CLI self-test suite (Sources/ParserCLI/main.swift) so the same
// coverage runs in Xcode's test navigator once Xcode is installed.
final class PlanParserTests: XCTestCase {
    let parser = PlanParser()

    private func assertPlan(_ message: String,
                            _ category: PlanCategory,
                            titleContains fragment: String? = nil,
                            file: StaticString = #filePath, line: UInt = #line) {
        guard let plan = parser.parse(message) else {
            return XCTFail("No parse for: \(message)", file: file, line: line)
        }
        XCTAssertGreaterThanOrEqual(plan.confidence, PlanParser.suggestionThreshold,
                                    "Expected confident plan for: \(message)", file: file, line: line)
        XCTAssertEqual(plan.category, category, "Wrong category for: \(message)", file: file, line: line)
        if let fragment {
            XCTAssertTrue(plan.title.localizedCaseInsensitiveContains(fragment),
                          "Title \"\(plan.title)\" missing \"\(fragment)\"", file: file, line: line)
        }
    }

    private func assertNotPlan(_ message: String,
                               file: StaticString = #filePath, line: UInt = #line) {
        guard let plan = parser.parse(message) else { return }
        XCTAssertLessThan(plan.confidence, PlanParser.suggestionThreshold,
                          "Should not be confident for: \(message)", file: file, line: line)
    }

    func testRestaurants() {
        assertPlan("we should totally try that new ramen place on 5th", .restaurant, titleContains: "ramen")
        assertPlan("i've been dying to try the omakase at Sushi Noz", .restaurant, titleContains: "Sushi Noz")
    }

    func testMoviesAndShows() {
        assertPlan("omg we HAVE to watch Past Lives", .movie, titleContains: "Past Lives")
        assertPlan("we need to binge season 2 of Severance", .show, titleContains: "Severance")
    }

    func testBooksAndMusic() {
        assertPlan("have you read Tomorrow, and Tomorrow, and Tomorrow?", .book, titleContains: "Tomorrow")
        assertPlan("you gotta listen to the new Japanese Breakfast album", .music, titleContains: "Japanese Breakfast")
    }

    func testEventsAndActivities() {
        assertPlan("let's go to the Renaissance faire next month!!", .event, titleContains: "Renaissance faire")
        assertPlan("wanna go hiking at Bear Mountain this fall?", .activity, titleContains: "Bear Mountain")
        assertPlan("i want to see the Hockney exhibit before it closes", .event, titleContains: "Hockney")
    }

    func testTravel() {
        assertPlan("let's book flights to Tokyo!!", .travel, titleContains: "Tokyo")
        assertPlan("let's do a road trip down the coast one day", .travel, titleContains: "coast")
    }

    func testURLSignals() {
        guard let plan = parser.parse("https://www.yelp.com/biz/lucali-brooklyn we should go") else {
            return XCTFail("No parse")
        }
        XCTAssertEqual(plan.category, .restaurant)
        XCTAssertNotNil(plan.url)
    }

    func testWorkTalkIsRejected() {
        assertNotPlan("we should circle back on the report tomorrow")
        assertNotPlan("let's sync about the budget before the meeting")
        assertNotPlan("ok sounds good")
    }

    func testSourceTextIsPreserved() {
        let message = "we should totally try that new ramen place on 5th"
        XCTAssertEqual(parser.parse(message)?.sourceText, message)
    }

    func testParseAllFiltersLowConfidenceLines() {
        let convo = """
        ok sounds good
        we should totally try that new ramen place on 5th
        lol
        omg we HAVE to watch Past Lives
        """
        let plans = parser.parseAll(convo)
        XCTAssertEqual(plans.count, 2)
    }
}
