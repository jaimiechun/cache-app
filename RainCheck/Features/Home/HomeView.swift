import SwiftUI
import CoreData
import RainCheckKit

/// Home is person-first, not category-first: each card is a circle — you and
/// the people you make plans with — because "things with Maya" is how people
/// actually remember these promises.
struct HomeView: View {
    @Environment(\.managedObjectContext) private var context
    @FetchRequest(sortDescriptors: [SortDescriptor(\CDCircle.createdAt, order: .forward)])
    private var circles: FetchedResults<CDCircle>

    @StateObject private var clipboard = ClipboardWatcher()
    @State private var showingQuickAdd = false
    @State private var quickAddSeedText: String?
    @State private var showingNewCircle = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    captureField

                    if let suggestion = clipboard.suggestion {
                        clipboardBanner(suggestion)
                    }

                    if circles.isEmpty {
                        EmptyState(symbol: "heart.text.square",
                                   title: "No lists yet",
                                   message: "Start a list with someone you keep saying “we should…” to.")
                    } else {
                        ForEach(circles) { circle in
                            NavigationLink(value: circle.objectID) {
                                CircleCard(circle: circle)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Theme.paper)
            .navigationTitle("RainCheck")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNewCircle = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .navigationDestination(for: NSManagedObjectID.self) { objectID in
                if let circle = try? context.existingObject(with: objectID) as? CDCircle {
                    CircleDetailView(circle: circle)
                }
            }
            .sheet(isPresented: $showingQuickAdd) {
                QuickAddView(seedText: quickAddSeedText)
                    .onDisappear { quickAddSeedText = nil }
            }
            .sheet(isPresented: $showingNewCircle) {
                NewCircleSheet()
            }
            .onAppear { clipboard.check() }
        }
        .fontDesign(.serif)
    }

    private var captureField: some View {
        Button {
            showingQuickAdd = true
        } label: {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.coral)
                Text("Paste or type a “we should…”")
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .font(.subheadline)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.black.opacity(0.06)))
        }
        .buttonStyle(.plain)
    }

    private func clipboardBanner(_ suggestion: String) -> some View {
        Button {
            quickAddSeedText = UIPasteboard.general.string
            showingQuickAdd = true
            clipboard.dismiss()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "doc.on.clipboard")
                VStack(alignment: .leading, spacing: 2) {
                    Text(suggestion).font(.subheadline.weight(.medium))
                    Text("Tap to turn it into a plan").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    clipboard.dismiss()
                } label: {
                    Image(systemName: "xmark").font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.coral.opacity(0.1)))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Circle card

private struct CircleCard: View {
    @ObservedObject var circle: CDCircle

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(circle.displayEmoji).font(.title2)
                Text(circle.displayName).font(.display(20))
                Spacer()
                memberAvatars
            }
            if let next = circle.openPlans.first {
                HStack(spacing: 6) {
                    Image(systemName: next.category.symbolName)
                        .foregroundStyle(Theme.tint(for: next.category))
                    Text(next.displayTitle)
                        .lineLimit(1)
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
            }
            HStack {
                Text("\(circle.openPlans.count) to do")
                if !circle.donePlans.isEmpty {
                    Text("·")
                    Text("\(circle.donePlans.count) memories")
                }
            }
            .font(.caption)
            .foregroundStyle(.tertiary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.black.opacity(0.05)))
    }

    private var memberAvatars: some View {
        HStack(spacing: -8) {
            ForEach(Array((circle.people ?? []).prefix(3)), id: \.objectID) { person in
                InitialsAvatar(name: person.displayName)
                    .overlay(Circle().strokeBorder(Theme.card, lineWidth: 2))
            }
        }
    }
}

// MARK: - New circle sheet

private struct NewCircleSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var emoji = "💛"
    private let emojiOptions = ["💛", "🍜", "🎬", "✈️", "🏔️", "🎟️", "📚", "🌊", "🌆", "👯"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Who's this list with?") {
                    TextField("e.g. Maya, Mom, The group chat", text: $name)
                }
                Section("Pick an emoji") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(emojiOptions, id: \.self) { option in
                                Button {
                                    emoji = option
                                } label: {
                                    Text(option)
                                        .font(.title2)
                                        .padding(8)
                                        .background(Circle().fill(emoji == option ? Theme.coral.opacity(0.2) : .clear))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .navigationTitle("New list")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let persistence = PersistenceController.shared
                        persistence.addCircle(name: name.isEmpty ? "Us" : "With \(name)", emoji: emoji)
                        persistence.save()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
