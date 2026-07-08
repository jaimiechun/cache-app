import Foundation

/// The result of running a raw message through `PlanParser`.
public struct ParsedPlan: Equatable, Sendable {
    /// Cleaned, human-readable title suitable for a list row.
    public var title: String
    public var category: PlanCategory
    /// The trigger phrase that made us believe this is a plan ("we should", "let's", …).
    public var triggerPhrase: String?
    /// First URL found in the message, if any.
    public var url: URL?
    /// 0…1. Below `PlanParser.suggestionThreshold` the app should ask instead of auto-suggesting.
    public var confidence: Double
    /// The original message, preserved verbatim — shown on the plan as the keepsake quote.
    public var sourceText: String

    public init(title: String,
                category: PlanCategory,
                triggerPhrase: String? = nil,
                url: URL? = nil,
                confidence: Double,
                sourceText: String) {
        self.title = title
        self.category = category
        self.triggerPhrase = triggerPhrase
        self.url = url
        self.confidence = confidence
        self.sourceText = sourceText
    }
}
