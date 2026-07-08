import SwiftUI
import RainCheckKit

/// RainCheck design language.
///
/// The product is a keepsake, not a task manager: warm paper background,
/// ink-dark text, serif display type for anything emotional (list names,
/// plan titles), rounded sans for controls. Each category gets one muted
/// accent so a busy list still reads calm.
enum Theme {
    static let paper = Color(red: 0.98, green: 0.96, blue: 0.93)
    static let ink = Color(red: 0.11, green: 0.10, blue: 0.09)
    static let coral = Color(red: 0.91, green: 0.42, blue: 0.30)
    static let card = Color.white

    static func tint(for category: PlanCategory) -> Color {
        switch category {
        case .restaurant: Color(red: 0.91, green: 0.42, blue: 0.30) // coral
        case .cafe:       Color(red: 0.64, green: 0.45, blue: 0.28) // roast
        case .movie:      Color(red: 0.36, green: 0.42, blue: 0.75) // indigo
        case .show:       Color(red: 0.48, green: 0.36, blue: 0.71) // violet
        case .book:       Color(red: 0.76, green: 0.55, blue: 0.18) // mustard
        case .music:      Color(red: 0.83, green: 0.36, blue: 0.53) // magenta
        case .event:      Color(red: 0.86, green: 0.32, blue: 0.36) // ticket red
        case .travel:     Color(red: 0.25, green: 0.55, blue: 0.65) // sea
        case .activity:   Color(red: 0.38, green: 0.58, blue: 0.38) // sage
        case .place:      Color(red: 0.55, green: 0.51, blue: 0.45) // stone
        case .other:      Color(red: 0.52, green: 0.48, blue: 0.58) // dusk
        }
    }
}

extension Font {
    /// Serif display for names and titles — the "keepsake" voice.
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}
