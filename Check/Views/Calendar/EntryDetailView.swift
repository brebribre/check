import SwiftUI

struct EntryDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    let entry: MoodEntry
    var onDelete: () -> Void

    @State private var showDeleteAlert = false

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
                    // Date
                    Text(formattedDate)
                        .font(.appCaption)
                        .foregroundColor(.textTertiary)
                        .padding(.top, 8)

                    // Emoji + Label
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

                    // Note
                    if let note = entry.note, !note.isEmpty {
                        Text(note)
                            .font(.appBody)
                            .foregroundColor(.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                            .padding(.vertical, 16)
                            .frame(maxWidth: .infinity)
                            .background(Color.white)
                            .cornerRadius(12)
                            .padding(.horizontal, 16)
                    }

                    // Tags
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

                    // Actions
                    VStack(spacing: 12) {
                        Button(action: { dismiss() }) {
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
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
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
