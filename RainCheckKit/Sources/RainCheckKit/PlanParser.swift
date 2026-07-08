import Foundation

/// Turns raw message text ("omg we HAVE to watch Past Lives") into a structured plan.
///
/// Pure heuristics, fully on-device, deterministic: trigger phrases signal intent,
/// verbs and keywords vote on a category, and the title is the remainder of the
/// sentence after cleanup. No text ever leaves the device.
public struct PlanParser: Sendable {

    /// Below this confidence the UI should ask the user instead of auto-filing.
    public static let suggestionThreshold = 0.5

    public init() {}

    // MARK: - Public API

    /// Parse a single message. Returns nil only for effectively-empty input.
    public func parse(_ text: String) -> ParsedPlan? {
        let source = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !source.isEmpty else { return nil }

        let url = Self.firstURL(in: source)
        // Work on the text with the URL removed so it doesn't pollute the title.
        var working = source
        if let url { working = working.replacingOccurrences(of: url.absoluteString, with: " ") }
        working = working.trimmingCharacters(in: .whitespacesAndNewlines)

        var confidence = 0.0
        var scores: [PlanCategory: Int] = [:]

        // 1. Trigger phrase ("we should…", "let's…", "have you read…")
        var remainder = working
        var trigger: String?
        if let hit = Self.matchTrigger(in: working) {
            trigger = hit.phrase
            remainder = hit.remainder
            confidence += hit.weight
            if let hint = hit.hint { scores[hint.category, default: 0] += hint.points }
        }

        // 2. Leading verbs carry category information ("watch" → movie, "read" → book)
        let stripped = Self.stripLeadingVerbs(from: remainder)
        remainder = stripped.remainder
        for hint in stripped.hints { scores[hint.category, default: 0] += hint.points }

        // 3. Keyword vote over the whole message
        let lowered = working.lowercased()
        for (category, keywords) in Self.keywords {
            for keyword in keywords where Self.contains(lowered, word: keyword.word) {
                scores[category, default: 0] += keyword.points
            }
        }

        // 4. A recognizable link is a strong signal (Yelp → restaurant, Letterboxd → movie)
        if let url, let fromURL = Self.category(forHost: url.host()?.lowercased() ?? "") {
            scores[fromURL, default: 0] += 6
            confidence += 0.2
        } else if url != nil {
            confidence += 0.1
        }

        let category = scores.filter { $0.value > 0 }.max { a, b in
            a.value == b.value ? Self.tieBreak(a.key) < Self.tieBreak(b.key) : a.value < b.value
        }?.key ?? .other

        if category != .other, category != .place { confidence += 0.25 }
        else if category == .place { confidence += 0.1 }

        // 5. Title cleanup
        var title = Self.cleanTitle(remainder)
        if title.isEmpty {
            if let host = url?.host() {
                title = host.replacingOccurrences(of: "www.", with: "")
            } else {
                title = String(working.prefix(60))
                confidence *= 0.3
            }
        } else if (3...80).contains(title.count) {
            confidence += 0.15
        }

        // 6. Logistics-speak ("circle back on the report") is not a plan
        if Self.workTalk.firstMatch(in: lowered) != nil {
            confidence = min(confidence, 0.25)
        }

        return ParsedPlan(title: title,
                          category: category,
                          triggerPhrase: trigger,
                          url: url,
                          confidence: min(confidence, 1.0),
                          sourceText: source)
    }

    /// Parse multi-line text (a pasted conversation, OCR output). Returns only
    /// plans confident enough to suggest.
    public func parseAll(_ text: String) -> [ParsedPlan] {
        text.split(whereSeparator: \.isNewline)
            .compactMap { parse(String($0)) }
            .filter { $0.confidence >= Self.suggestionThreshold }
    }

    // MARK: - Triggers

    private struct Hint { let category: PlanCategory; let points: Int }

    private struct Trigger {
        let regex: NSRegularExpression
        let weight: Double
        let hint: Hint?

        init(_ pattern: String, weight: Double = 0.5, hint: Hint? = nil) {
            // Triggers anchor anywhere in the message; text after the match is the title candidate.
            self.regex = try! NSRegularExpression(pattern: pattern, options: [.caseInsensitive])
            self.weight = weight
            self.hint = hint
        }
    }

    private static let triggers: [Trigger] = [
        Trigger(#"\bwe should (totally |definitely |really |all )*"#),
        Trigger(#"\blet'?s "#),
        Trigger(#"\bi('| a)?m dying to "#),
        Trigger(#"\bi('|’)?ve been (dying|meaning|wanting) to "#),
        Trigger(#"\bi (really |so )?(want|wanna|need) to "#),
        Trigger(#"\bwe (need|have|got|gotta|have got) to "#),
        Trigger(#"\bwe could "#, weight: 0.4),
        Trigger(#"\b(i'?d|we'?d|i would|we would) love to "#),
        Trigger(#"\bwanna "#, weight: 0.45),
        Trigger(#"\b(are you |you )?down to "#, weight: 0.45),
        Trigger(#"\byou ((have|need|got) to|gotta) "#, weight: 0.45),
        Trigger(#"\bhave you (ever )?been to "#, weight: 0.45, hint: Hint(category: .place, points: 1)),
        Trigger(#"\bhave you (ever )?seen "#, weight: 0.45, hint: Hint(category: .movie, points: 2)),
        Trigger(#"\bhave you (ever )?read "#, weight: 0.45, hint: Hint(category: .book, points: 3)),
        Trigger(#"\bhave you (ever )?tried "#, weight: 0.45, hint: Hint(category: .restaurant, points: 1)),
        Trigger(#"\badd (this|it|that) to (the|our) list\b"#, weight: 0.5),
    ]

    private static func matchTrigger(in text: String)
        -> (phrase: String, remainder: String, weight: Double, hint: Hint?)? {
        let range = NSRange(text.startIndex..., in: text)
        var best: (match: NSTextCheckingResult, trigger: Trigger)?
        for trigger in triggers {
            guard let match = trigger.regex.firstMatch(in: text, range: range) else { continue }
            // Prefer the earliest trigger in the message.
            if best == nil || match.range.location < best!.match.range.location {
                best = (match, trigger)
            }
        }
        guard let best, let matchRange = Range(best.match.range, in: text) else { return nil }
        let phrase = String(text[matchRange]).trimmingCharacters(in: .whitespaces)
        let remainder = String(text[matchRange.upperBound...])
        return (phrase, remainder, best.trigger.weight, best.trigger.hint)
    }

    // MARK: - Leading verbs

    private static let verbPrefixes: [(pattern: String, hint: Hint?)] = [
        (#"^book (a |some )?(flight|flights|hotel|trip|airbnb)s? (to |in |for )?"#, Hint(category: .travel, points: 4)),
        (#"^book tickets (to |for )?"#, Hint(category: .event, points: 3)),
        (#"^take a trip to "#, Hint(category: .travel, points: 4)),
        (#"^go check out "#, nil),
        (#"^check out "#, nil),
        (#"^go see "#, Hint(category: .event, points: 1)),
        (#"^go (to|and) "#, nil),
        (#"^go "#, nil),
        (#"^eat(ing)? at "#, Hint(category: .restaurant, points: 3)),
        (#"^grab "#, nil),
        (#"^watch(ing)? "#, Hint(category: .movie, points: 2)),
        (#"^see "#, Hint(category: .movie, points: 1)),
        (#"^read(ing)? "#, Hint(category: .book, points: 3)),
        (#"^listen(ing)? to "#, Hint(category: .music, points: 3)),
        (#"^visit(ing)? "#, Hint(category: .place, points: 1)),
        (#"^stay(ing)? at "#, Hint(category: .travel, points: 2)),
        (#"^hit up "#, Hint(category: .place, points: 1)),
        (#"^try(ing)? "#, Hint(category: .restaurant, points: 1)),
        (#"^(do|make|get) "#, nil),
    ]

    private static func stripLeadingVerbs(from text: String) -> (remainder: String, hints: [Hint]) {
        var remainder = text.trimmingCharacters(in: .whitespaces)
        var hints: [Hint] = []
        var changed = true
        while changed {
            changed = false
            for (pattern, hint) in verbPrefixes {
                let regex = try! NSRegularExpression(pattern: pattern, options: [.caseInsensitive])
                let range = NSRange(remainder.startIndex..., in: remainder)
                if let match = regex.firstMatch(in: remainder, range: range),
                   let matchRange = Range(match.range, in: remainder) {
                    remainder = String(remainder[matchRange.upperBound...])
                    if let hint { hints.append(hint) }
                    changed = true
                    break
                }
            }
        }
        return (remainder, hints)
    }

    // MARK: - Keywords

    private struct Keyword { let word: String; let points: Int }

    private static func kw(_ pairs: [(String, Int)]) -> [Keyword] {
        pairs.map { Keyword(word: $0.0, points: $0.1) }
    }

    private static let keywords: [PlanCategory: [Keyword]] = [
        .restaurant: kw([("restaurant", 3), ("dinner", 3), ("lunch", 2), ("brunch", 3),
                         ("omakase", 3), ("sushi", 3), ("ramen", 3), ("taco", 3), ("tacos", 3),
                         ("pizza", 3), ("bbq", 3), ("dumpling", 3), ("dumplings", 3), ("pho", 3),
                         ("noodles", 3), ("burger", 3), ("wings", 2), ("curry", 2), ("oysters", 3),
                         ("steakhouse", 3), ("bakery", 2), ("michelin", 3), ("eat", 2), ("food", 1)]),
        .cafe: kw([("coffee", 3), ("cafe", 3), ("café", 3), ("espresso", 3), ("latte", 3),
                   ("matcha", 3), ("boba", 3), ("bubble tea", 3), ("croissant", 2), ("pastry", 2)]),
        .movie: kw([("movie", 3), ("film", 3), ("cinema", 3), ("imax", 3), ("a24", 3),
                    ("trailer", 2), ("screening", 2)]),
        .show: kw([("series", 3), ("season", 2), ("episode", 2), ("netflix", 2), ("hulu", 2),
                   ("binge", 3), ("k-drama", 3), ("anime", 3)]),
        .book: kw([("book", 2), ("novel", 3), ("memoir", 3), ("author", 2), ("audiobook", 3),
                   ("goodreads", 3), ("paperback", 3)]),
        .music: kw([("album", 3), ("song", 3), ("playlist", 3), ("spotify", 2), ("vinyl", 3),
                    ("mixtape", 3)]),
        .event: kw([("concert", 4), ("tickets", 2), ("festival", 3), ("gig", 3), ("tour", 2),
                    ("expo", 3), ("exhibit", 3), ("exhibition", 3), ("comedy", 2), ("standup", 3),
                    ("stand-up", 3), ("broadway", 3), ("musical", 2), ("fair", 2), ("faire", 3),
                    ("game", 1), ("match", 1), ("show", 1)]),
        .travel: kw([("trip", 3), ("travel", 3), ("flight", 3), ("flights", 3), ("vacation", 3),
                     ("getaway", 3), ("road trip", 4), ("airbnb", 2), ("hotel", 2), ("passport", 2),
                     ("weekend in", 3)]),
        .activity: kw([("hike", 3), ("hiking", 3), ("climb", 2), ("climbing", 3), ("kayak", 3),
                       ("ski", 3), ("snowboard", 3), ("camping", 3), ("picnic", 3), ("museum", 3),
                       ("gallery", 2), ("pottery", 3), ("bowling", 3), ("arcade", 3),
                       ("escape room", 4), ("mini golf", 4), ("bike", 2), ("surf", 2),
                       ("beach", 2), ("class", 1), ("workshop", 2), ("park", 1)]),
        .place: kw([("bar", 2), ("rooftop", 2), ("speakeasy", 3), ("cocktail", 2), ("spot", 1),
                    ("place", 1)]),
    ]

    /// Whole-word match so "bar" doesn't fire inside "barbecue".
    private static func contains(_ text: String, word: String) -> Bool {
        guard let regex = try? NSRegularExpression(
            pattern: #"\b"# + NSRegularExpression.escapedPattern(for: word) + #"\b"#,
            options: [.caseInsensitive]) else { return false }
        return regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    /// Deterministic tie-break: more specific categories win over generic ones.
    private static func tieBreak(_ category: PlanCategory) -> Int {
        switch category {
        case .place: 0
        case .other: 1
        default: 2
        }
    }

    // MARK: - URLs

    private static func firstURL(in text: String) -> URL? {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let range = NSRange(text.startIndex..., in: text)
        guard let match = detector?.firstMatch(in: text, range: range),
              let url = match.url, url.scheme?.hasPrefix("http") == true else { return nil }
        return url
    }

    private static let hostCategories: [(suffixes: [String], category: PlanCategory)] = [
        (["yelp.com", "opentable.com", "resy.com", "beliapp.com"], .restaurant),
        (["letterboxd.com", "imdb.com", "rottentomatoes.com", "fandango.com"], .movie),
        (["goodreads.com", "thestorygraph.com"], .book),
        (["spotify.com", "music.apple.com", "bandcamp.com", "soundcloud.com"], .music),
        (["eventbrite.com", "ticketmaster.com", "dice.fm", "songkick.com", "stubhub.com", "axs.com"], .event),
        (["airbnb.com", "booking.com", "expedia.com", "kayak.com", "tripadvisor.com", "hopper.com"], .travel),
        (["netflix.com", "hulu.com", "max.com", "disneyplus.com"], .show),
        (["maps.google.com", "goo.gl", "maps.apple.com"], .place),
    ]

    private static func category(forHost host: String) -> PlanCategory? {
        for entry in hostCategories where entry.suffixes.contains(where: { host.hasSuffix($0) }) {
            return entry.category
        }
        return nil
    }

    // MARK: - Title cleanup

    private static let danglers = ["sometime", "someday", "one day", "at some point", "together",
                                   "with me", "when we're free", "when we are free", "tho",
                                   "though", "lol", "haha", "omg", "fr", "ngl", "pls", "please"]

    private static func cleanTitle(_ raw: String) -> String {
        var title = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        // Drop weak leading demonstratives left behind by verb stripping.
        for prefix in ["that ", "this ", "some "] where title.lowercased().hasPrefix(prefix) {
            title = String(title.dropFirst(prefix.count))
        }

        var changed = true
        while changed {
            changed = false
            title = title.trimmingCharacters(in: .whitespaces)
            while let last = title.unicodeScalars.last,
                  CharacterSet(charactersIn: ".!?…,;:").contains(last) || last.properties.isEmoji && !last.isASCII {
                title = String(title.dropLast())
                changed = true
            }
            let lowered = title.lowercased()
            for dangler in danglers where lowered.hasSuffix(" " + dangler) || lowered == dangler {
                title = String(title.dropLast(dangler.count)).trimmingCharacters(in: .whitespaces)
                changed = true
            }
        }

        title = title.trimmingCharacters(in: .whitespaces)
        guard let first = title.first else { return title }
        return first.uppercased() + title.dropFirst()
    }

    // MARK: - Work talk

    private static let workTalk = try! NSRegularExpression(
        pattern: #"\b(talk|chat) about\b|\bcircle back\b|\bfollow up\b|\bsync\b|\bemail\b|\binvoice\b|\bbudget\b|\breport\b|\bmeeting\b|\bdeadline\b|\bstandup at\b"#,
        options: [.caseInsensitive])
}

private extension NSRegularExpression {
    func firstMatch(in text: String) -> NSTextCheckingResult? {
        firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
    }
}
