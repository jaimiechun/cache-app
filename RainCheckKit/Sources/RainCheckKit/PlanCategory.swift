import Foundation

/// The kinds of "we should..." plans RainCheck understands.
/// Raw values are stored in Core Data / CloudKit, so they must stay stable.
public enum PlanCategory: String, CaseIterable, Codable, Sendable, Identifiable {
    case restaurant
    case cafe
    case movie
    case show        // TV / streaming series
    case book
    case music
    case event       // concerts, festivals, games, exhibitions
    case travel
    case activity    // hikes, classes, museums, "try that thing"
    case place       // a spot with no stronger signal ("that rooftop bar")
    case other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .restaurant: "Restaurant"
        case .cafe:       "Café"
        case .movie:      "Movie"
        case .show:       "Show"
        case .book:       "Book"
        case .music:      "Music"
        case .event:      "Event"
        case .travel:     "Trip"
        case .activity:   "Activity"
        case .place:      "Place"
        case .other:      "Someday"
        }
    }

    /// SF Symbol used across the app and share extension.
    public var symbolName: String {
        switch self {
        case .restaurant: "fork.knife"
        case .cafe:       "cup.and.saucer.fill"
        case .movie:      "film.fill"
        case .show:       "play.tv.fill"
        case .book:       "book.fill"
        case .music:      "music.note"
        case .event:      "ticket.fill"
        case .travel:     "airplane"
        case .activity:   "figure.hiking"
        case .place:      "mappin.and.ellipse"
        case .other:      "sparkles"
        }
    }

    public var emoji: String {
        switch self {
        case .restaurant: "🍜"
        case .cafe:       "☕️"
        case .movie:      "🎬"
        case .show:       "📺"
        case .book:       "📚"
        case .music:      "🎧"
        case .event:      "🎟️"
        case .travel:     "✈️"
        case .activity:   "🥾"
        case .place:      "📍"
        case .other:      "✨"
        }
    }
}
