import SwiftUI
import CoreData
import CoreHaptics

class CheckInViewModel: ObservableObject {
    @Published var selectedScore: MoodScore?
    @Published var noteText: String = ""
    @Published var isExistingEntry: Bool = false
    @Published var showCompletionAnimation: Bool = false
    @Published var isFirstEverCheckIn: Bool = false

    private var existingEntry: MoodEntry?

    func loadTodayEntry(context: NSManagedObjectContext) {
        let today = Calendar.current.startOfDay(for: Date())
        if let entry = MoodEntry.fetchEntry(for: today, in: context) {
            existingEntry = entry
            selectedScore = MoodScore(rawValue: entry.score)
            noteText = entry.note ?? ""
            isExistingEntry = true
        }
    }

    func save(context: NSManagedObjectContext) {
        guard let score = selectedScore else { return }

        let allEntries = MoodEntry.fetchAllEntries(in: context)
        isFirstEverCheckIn = allEntries.isEmpty && !isExistingEntry

        _ = MoodEntry.create(
            in: context,
            score: score.rawValue,
            note: noteText.isEmpty ? nil : noteText
        )

        // Update streak
        do {
            try context.save()
            showCompletionAnimation = true
        } catch {
            print("Failed to save mood entry: \(error)")
        }
    }

    func triggerHaptic() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }
}
