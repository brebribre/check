import SwiftUI

struct EntryDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let entry: MoodEntry
    var onDelete: () -> Void

    @State private var showDeleteAlert = false
    @State private var isEditing = false
    @State private var editScore: MoodScore?
    @State private var editNote: String = ""

    private var formattedDate: String {
        guard let date = entry.date else { return "" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, d MMMM yyyy"
        return formatter.string(from: date)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground
                    .ignoresSafeArea()

                VStack(spacing: 24) {
                    Text(formattedDate)
                        .font(.appCaption)
                        .foregroundColor(.textTertiary)
                        .padding(.top, 8)

                    if isEditing {
                        editingContent
                    } else {
                        readOnlyContent
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(isEditing ? "Cancel" : "Done") {
                        if isEditing {
                            isEditing = false
                        } else {
                            dismiss()
                        }
                    }
                    .foregroundColor(.sage)
                }
            }
            .alert("Delete Entry", isPresented: $showDeleteAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    viewContext.delete(entry)
                    try? viewContext.save()
                    onDelete()
                }
            } message: {
                Text("Are you sure you want to delete this mood entry? This cannot be undone.")
            }
        }
    }

    // MARK: - Read-Only View

    private var readOnlyContent: some View {
        VStack(spacing: 24) {
            if let mood = entry.moodScore {
                VStack(spacing: 8) {
                    Text(mood.emoji)
                        .font(.system(size: 64))
                    Text(mood.label)
                        .font(.system(.title2, design: .serif, weight: .semibold))
                        .foregroundColor(mood.color)
                    Text("\(mood.rawValue) / 5")
                        .font(.appCaption)
                        .foregroundColor(.textTertiary)
                }
            }

            if let note = entry.note, !note.isEmpty {
                Text(note)
                    .font(.appBody)
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity)
                    .background(Color.cardBackground)
                    .cornerRadius(12)
                    .padding(.horizontal, 16)
            }

            if !entry.tags.isEmpty {
                FlowLayout(spacing: 8) {
                    ForEach(entry.tags, id: \.self) { tag in
                        Text(tag)
                            .font(.appCaption)
                            .foregroundColor(.sage)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.sageFill)
                            .cornerRadius(16)
                    }
                }
                .padding(.horizontal, 16)
            }

            Spacer()

            VStack(spacing: 12) {
                Button(action: {
                    editScore = entry.moodScore
                    editNote = entry.note ?? ""
                    withAnimation(reduceMotion ? .none : .easeInOut(duration: 0.25)) {
                        isEditing = true
                    }
                }) {
                    Text("Edit Entry")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.sage)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.sageFill)
                        .cornerRadius(12)
                }

                Button(action: { showDeleteAlert = true }) {
                    Text("Delete Entry")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundColor(.mood1)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }

    // MARK: - Editing View

    private var editingContent: some View {
        VStack(spacing: 24) {
            Text("How were you feeling?")
                .font(.system(.title3, design: .serif, weight: .semibold))
                .foregroundColor(.textPrimary)

            HStack(spacing: 20) {
                ForEach(MoodScore.allCases, id: \.rawValue) { mood in
                    Button {
                        withAnimation(reduceMotion ? .none : .spring(response: 0.3, dampingFraction: 0.6)) {
                            editScore = mood
                        }
                    } label: {
                        Text(mood.emoji)
                            .font(.system(size: 40))
                            .scaleEffect(editScore == mood ? 1.3 : 1.0)
                            .opacity(editScore != nil && editScore != mood ? 0.4 : 1.0)
                    }
                    .buttonStyle(.plain)
                    .animation(reduceMotion ? .none : .spring(response: 0.3, dampingFraction: 0.6), value: editScore)
                }
            }

            if let score = editScore {
                Text(score.label)
                    .font(.appBody)
                    .foregroundColor(score.color)
            }

            VStack(alignment: .trailing, spacing: 4) {
                TextField("What shaped this day? (optional)", text: $editNote, axis: .vertical)
                    .font(.appBody)
                    .foregroundColor(.textPrimary)
                    .padding(16)
                    .background(Color.cardBackground)
                    .cornerRadius(12)
                    .lineLimit(3...6)

                if editNote.count > 240 {
                    Text("\(editNote.count)/280")
                        .font(.appCaption)
                        .foregroundColor(editNote.count > 280 ? .mood1 : .textTertiary)
                }
            }
            .padding(.horizontal, 24)

            Spacer()

            Button(action: saveEdit) {
                Text("Save Changes")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(editScore != nil ? Color.sage : Color.textTertiary)
                    .cornerRadius(14)
            }
            .disabled(editScore == nil || editNote.count > 280)
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }

    private func saveEdit() {
        guard let score = editScore else { return }
        entry.score = score.rawValue
        entry.note = editNote.isEmpty ? nil : editNote
        try? viewContext.save()
        withAnimation(reduceMotion ? .none : .easeInOut(duration: 0.25)) {
            isEditing = false
        }
    }
}

// MARK: - Simple Flow Layout for Tags
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = layout(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func layout(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), positions)
    }
}
