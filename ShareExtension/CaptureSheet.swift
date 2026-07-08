import SwiftUI
import CoreData
import RainCheckKit

/// The 3-second capture moment. Design goals: parse result visible instantly,
/// one thumb-tap to save, editing possible but never required.
struct CaptureSheet: View {
    let sharedText: String
    let sourceApp: String?
    let onSave: () -> Void
    let onCancel: () -> Void

    @State private var title = ""
    @State private var category: PlanCategory = .other
    @State private var parsed: ParsedPlan?
    @State private var circles: [CDCircle] = []
    @State private var selectedCircleID: NSManagedObjectID?

    private let persistence = PersistenceController.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    SourceQuoteBubble(text: sharedText, date: .now, sourceApp: sourceApp)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Caught a plan").font(.caption).foregroundStyle(.secondary)
                        TextField("Title", text: $title)
                            .font(.display(20))
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                        CategoryPicker(selection: $category)
                    }

                    if !circles.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Whose list?").font(.caption).foregroundStyle(.secondary)
                            ForEach(circles, id: \.objectID) { circle in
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
            }
            .background(Theme.paper)
            .navigationTitle("RainCheck")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: prepare)
            .tint(Theme.coral)
        }
    }

    private func prepare() {
        let parser = PlanParser()
        if let result = parser.parse(sharedText) {
            parsed = result
            title = result.title
            category = result.category
        } else {
            title = String(sharedText.prefix(60))
        }

        let request = NSFetchRequest<CDCircle>(entityName: "CDCircle")
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]
        circles = (try? persistence.viewContext.fetch(request)) ?? []
        selectedCircleID = circles.first?.objectID
    }

    private func save() {
        let circle = selectedCircleID.flatMap {
            try? persistence.viewContext.existingObject(with: $0) as? CDCircle
        }
        var plan = parsed ?? ParsedPlan(title: title, category: category, confidence: 1, sourceText: sharedText)
        plan.title = title
        plan.category = category
        persistence.addPlan(from: plan, to: circle, sourceApp: sourceApp)
        persistence.save()
        onSave()
    }
}
