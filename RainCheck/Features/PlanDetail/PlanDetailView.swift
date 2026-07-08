import SwiftUI
import RainCheckKit

struct PlanDetailView: View {
    @ObservedObject var plan: CDPlan
    @Environment(\.managedObjectContext) private var context
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    TextField("Title", text: Binding(
                        get: { plan.title ?? "" },
                        set: { plan.title = $0 }
                    ), axis: .vertical)
                    .font(.display(28))
                    .onSubmit { PersistenceController.shared.save() }

                    CategoryPicker(selection: Binding(
                        get: { plan.category },
                        set: { plan.category = $0; PersistenceController.shared.save() }
                    ))
                }

                // The original message — the reason this app exists.
                if let source = plan.sourceText {
                    SourceQuoteBubble(text: source, date: plan.createdAt, sourceApp: plan.sourceApp)
                }

                if let url = plan.url {
                    Link(destination: url) {
                        Label(url.host() ?? "Open link", systemImage: "link")
                            .font(.subheadline.weight(.medium))
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Notes").font(.caption).foregroundStyle(.secondary)
                    TextField("Add a note — dates, who suggested it, anything.", text: Binding(
                        get: { plan.note ?? "" },
                        set: { plan.note = $0.isEmpty ? nil : $0 }
                    ), axis: .vertical)
                    .lineLimit(3...8)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                    .onSubmit { PersistenceController.shared.save() }
                }

                Button {
                    withAnimation(.snappy) { PersistenceController.shared.toggleDone(plan) }
                } label: {
                    Label(plan.isDone ? "We did it! (undo)" : "Mark as done",
                          systemImage: plan.isDone ? "arrow.uturn.backward" : "checkmark.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(plan.isDone ? .secondary : Theme.tint(for: plan.category))
                .sensoryFeedback(.success, trigger: plan.isDone)

                Button(role: .destructive) {
                    context.delete(plan)
                    PersistenceController.shared.save()
                    dismiss()
                } label: {
                    Text("Delete plan").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding()
        }
        .background(Theme.paper)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { PersistenceController.shared.save() }
    }
}
