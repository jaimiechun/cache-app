import SwiftUI
import RainCheckKit

// MARK: - Category chip

struct CategoryChip: View {
    let category: PlanCategory
    var isSelected = false

    var body: some View {
        Label(category.displayName, systemImage: category.symbolName)
            .font(.footnote.weight(.medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                Capsule().fill(isSelected ? Theme.tint(for: category) : Theme.tint(for: category).opacity(0.12))
            )
            .foregroundStyle(isSelected ? .white : Theme.tint(for: category))
    }
}

/// Horizontal category picker used in the quick-add flow and share extension.
struct CategoryPicker: View {
    @Binding var selection: PlanCategory

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(PlanCategory.allCases) { category in
                    Button {
                        selection = category
                    } label: {
                        CategoryChip(category: category, isSelected: selection == category)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 2)
        }
    }
}

// MARK: - Plan row

struct PlanRow: View {
    @ObservedObject var plan: CDPlan
    var onToggle: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: plan.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(plan.isDone ? Theme.tint(for: plan.category) : .secondary.opacity(0.5))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                Text(plan.displayTitle)
                    .font(.display(17, weight: .medium))
                    .strikethrough(plan.isDone, color: .secondary)
                    .foregroundStyle(plan.isDone ? .secondary : Theme.ink)
                HStack(spacing: 6) {
                    Label(plan.category.displayName, systemImage: plan.category.symbolName)
                        .font(.caption)
                        .foregroundStyle(Theme.tint(for: plan.category))
                    if let date = plan.isDone ? plan.completedAt : plan.createdAt {
                        Text((plan.isDone ? "done " : "") + date.formatted(.dateTime.month(.abbreviated).day()))
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            Spacer(minLength: 0)
            if plan.sourceText != nil {
                Image(systemName: "quote.opening")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Source quote

/// The keepsake: the original message a plan came from, shown as a chat bubble.
struct SourceQuoteBubble: View {
    let text: String
    let date: Date?
    var sourceApp: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("“\(text)”")
                .font(.display(16, weight: .regular))
                .italic()
                .foregroundStyle(Theme.ink.opacity(0.85))
            HStack(spacing: 4) {
                Image(systemName: "bubble.left.fill")
                    .font(.caption2)
                Text(caption)
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.coral.opacity(0.08)))
        .overlay(
            RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.coral.opacity(0.2))
        )
    }

    private var caption: String {
        var parts: [String] = ["from your chat"]
        if let sourceApp, !sourceApp.isEmpty { parts = ["from \(sourceApp)"] }
        if let date { parts.append(date.formatted(.dateTime.month(.wide).day())) }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Avatars

struct InitialsAvatar: View {
    let name: String
    var size: CGFloat = 28

    var body: some View {
        Text(initials)
            .font(.system(size: size * 0.4, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Circle().fill(color))
    }

    private var initials: String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined()
    }

    private var color: Color {
        // Stable hue per name so avatars don't shuffle colors between launches.
        let hue = Double(abs(name.hashValue % 256)) / 256.0
        return Color(hue: hue, saturation: 0.45, brightness: 0.72)
    }
}

// MARK: - Empty state

struct EmptyState: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 40))
                .foregroundStyle(Theme.coral.opacity(0.6))
            Text(title)
                .font(.display(20))
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
    }
}
