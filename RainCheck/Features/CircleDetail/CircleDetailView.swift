import SwiftUI
import CoreData
import RainCheckKit

/// The running list for one circle: open plans up top, completed plans below
/// as "Memories" — done plans are kept, not discarded, because the point is
/// the history you build together.
struct CircleDetailView: View {
    @ObservedObject var circle: CDCircle
    @Environment(\.managedObjectContext) private var context

    @State private var filter: PlanCategory?
    @State private var showingShare = false
    @State private var showingQuickAdd = false

    private var openPlans: [CDPlan] {
        circle.openPlans.filter { filter == nil || $0.category == filter }
    }
    private var donePlans: [CDPlan] {
        circle.donePlans.filter { filter == nil || $0.category == filter }
    }
    private var presentCategories: [PlanCategory] {
        var seen: Set<PlanCategory> = []
        return circle.sortedPlans.compactMap { seen.insert($0.category).inserted ? $0.category : nil }
    }

    var body: some View {
        List {
            if presentCategories.count > 1 {
                Section {
                    filterRow
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
            }

            Section("Up next") {
                if openPlans.isEmpty {
                    Text("Nothing here yet — share a message to this list.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ForEach(openPlans, id: \.objectID) { plan in
                    row(for: plan)
                }
            }

            if !donePlans.isEmpty {
                Section("Memories") {
                    ForEach(donePlans, id: \.objectID) { plan in
                        row(for: plan)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.paper)
        .navigationTitle("\(circle.displayEmoji) \(circle.displayName)")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingShare = true
                } label: {
                    Image(systemName: "person.badge.plus")
                }
                .accessibilityLabel("Invite someone to this list")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingQuickAdd = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingShare) {
            CloudSharingSheet(circle: circle)
        }
        .sheet(isPresented: $showingQuickAdd) {
            QuickAddView(preselectedCircle: circle)
        }
    }

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    filter = nil
                } label: {
                    Text("All")
                        .font(.footnote.weight(.medium))
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Capsule().fill(filter == nil ? Theme.ink : Theme.ink.opacity(0.08)))
                        .foregroundStyle(filter == nil ? .white : Theme.ink)
                }
                .buttonStyle(.plain)
                ForEach(presentCategories) { category in
                    Button {
                        filter = filter == category ? nil : category
                    } label: {
                        CategoryChip(category: category, isSelected: filter == category)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func row(for plan: CDPlan) -> some View {
        NavigationLink {
            PlanDetailView(plan: plan)
        } label: {
            PlanRow(plan: plan) {
                withAnimation(.snappy) {
                    PersistenceController.shared.toggleDone(plan)
                }
            }
        }
        .listRowBackground(Theme.card)
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                context.delete(plan)
                PersistenceController.shared.save()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
