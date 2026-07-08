import SwiftUI
import CoreData
import RainCheckKit

/// Manual capture: paste or type a message and watch it become a structured
/// plan live. The same parser powers the share extension, so behavior is
/// identical everywhere.
struct QuickAddView: View {
    var seedText: String?
    var preselectedCircle: CDCircle?

    @Environment(\.dismiss) private var dismiss
    @FetchRequest(sortDescriptors: [SortDescriptor(\CDCircle.createdAt, order: .forward)])
    private var circles: FetchedResults<CDCircle>

    @State private var text = ""
    @State private var parsed: ParsedPlan?
    @State private var editedTitle = ""
    @State private var category: PlanCategory = .other
    @State private var selectedCircleID: NSManagedObjectID?

    private let parser = PlanParser()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("The message").font(.caption).foregroundStyle(.secondary)
                        TextField("“we should try that new ramen place…”", text: $text, axis: .vertical)
                            .lineLimit(2...6)
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                            .onChange(of: text) { _, newValue in reparse(newValue) }
                    }

                    if UIPasteboard.general.hasStrings, text.isEmpty {
                        Button {
                            if let pasted = UIPasteboard.general.string { text = pasted }
                        } label: {
                            Label("Paste from clipboard", systemImage: "doc.on.clipboard")
                                .font(.subheadline.weight(.medium))
                        }
                    }

                    if parsed != nil {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Here's the plan").font(.caption).foregroundStyle(.secondary)
                            TextField("Title", text: $editedTitle)
                                .font(.display(20))
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                            CategoryPicker(selection: $category)
                        }
                        .transition(.opacity.combined(with: .move(edge: .top)))

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Whose list?").font(.caption).foregroundStyle(.secondary)
                            ForEach(circles) { circle in
                                Button {
                                    selectedCircleID = circle.objectID
                                } label: {
                                    HStack {
                                        Text(circle.displayEmoji)
                                        Text(circle.displayName).font(.display(16, weight: .medium))
                                        Spacer()
                                        if selectedCircleID == circle.objectID {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(Theme.coral)
                                        }
                                    }
                                    .padding(12)
                                    .background(RoundedRectangle(cornerRadius: 14)
                                        .fill(selectedCircleID == circle.objectID ? Theme.coral.opacity(0.1) : Theme.card))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding()
                .animation(.snappy, value: parsed == nil)
            }
            .background(Theme.paper)
            .navigationTitle("New plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(editedTitle.trimmingCharacters(in: .whitespaces).isEmpty || selectedCircleID == nil)
                }
            }
            .onAppear {
                if let seedText { text = seedText; reparse(seedText) }
                selectedCircleID = preselectedCircle?.objectID ?? circles.first?.objectID
            }
        }
    }

    private func reparse(_ newValue: String) {
        guard let result = parser.parse(newValue) else {
            parsed = nil
            return
        }
        parsed = result
        editedTitle = result.title
        category = result.category
    }

    private func save() {
        let persistence = PersistenceController.shared
        let circle = selectedCircleID.flatMap {
            try? persistence.viewContext.existingObject(with: $0) as? CDCircle
        }
        var plan = parsed ?? ParsedPlan(title: editedTitle, category: category, confidence: 1, sourceText: text)
        plan.title = editedTitle
        plan.category = category
        persistence.addPlan(from: plan, to: circle)
        persistence.save()
        dismiss()
    }
}
