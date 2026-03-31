import Foundation
import CoreData

extension MoodEntry {
    static func create(
        in context: NSManagedObjectContext,
        score: Int16,
        note: String? = nil,
        tags: [String]? = nil,
        for date: Date = Date()
    ) -> MoodEntry {
        let normalizedDate = Calendar.current.startOfDay(for: date)

        // Check for existing entry on this day
        if let existing = fetchEntry(for: normalizedDate, in: context) {
            existing.score = score
            existing.note = note
            existing.tagsJSON = tags.flatMap { try? JSONEncoder().encode($0) }.flatMap { String(data: $0, encoding: .utf8) }
            existing.updatedAt = Date()
            return existing
        }

        let entry = MoodEntry(context: context)
        entry.id = UUID()
        entry.date = normalizedDate
        entry.score = score
        entry.note = note
        entry.tagsJSON = tags.flatMap { try? JSONEncoder().encode($0) }.flatMap { String(data: $0, encoding: .utf8) }
        entry.createdAt = Date()
        entry.updatedAt = Date()
        return entry
    }

    static func fetchEntry(for date: Date, in context: NSManagedObjectContext) -> MoodEntry? {
        let startOfDay = Calendar.current.startOfDay(for: date)
        let startOfNextDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!

        let request: NSFetchRequest<MoodEntry> = MoodEntry.fetchRequest()
        request.predicate = NSPredicate(format: "date >= %@ AND date < %@", startOfDay as NSDate, startOfNextDay as NSDate)
        request.fetchLimit = 1

        return try? context.fetch(request).first
    }

    static func fetchEntries(for month: Date, in context: NSManagedObjectContext) -> [MoodEntry] {
        let calendar = Calendar.current
        guard let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: month)),
              let endOfMonth = calendar.date(byAdding: DateComponents(month: 1), to: startOfMonth) else {
            return []
        }

        let request: NSFetchRequest<MoodEntry> = MoodEntry.fetchRequest()
        request.predicate = NSPredicate(format: "date >= %@ AND date < %@", startOfMonth as NSDate, endOfMonth as NSDate)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \MoodEntry.date, ascending: true)]

        return (try? context.fetch(request)) ?? []
    }

    static func fetchAllEntries(in context: NSManagedObjectContext) -> [MoodEntry] {
        let request: NSFetchRequest<MoodEntry> = MoodEntry.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \MoodEntry.date, ascending: true)]
        return (try? context.fetch(request)) ?? []
    }

    static func fetchEntries(from startDate: Date, to endDate: Date, in context: NSManagedObjectContext) -> [MoodEntry] {
        let request: NSFetchRequest<MoodEntry> = MoodEntry.fetchRequest()
        request.predicate = NSPredicate(format: "date >= %@ AND date < %@", startDate as NSDate, endDate as NSDate)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \MoodEntry.date, ascending: true)]
        return (try? context.fetch(request)) ?? []
    }

    var moodScore: MoodScore? {
        MoodScore(rawValue: score)
    }

    var tags: [String] {
        get {
            guard let json = tagsJSON, let data = json.data(using: .utf8) else { return [] }
            return (try? JSONDecoder().decode([String].self, from: data)) ?? []
        }
        set {
            tagsJSON = (try? JSONEncoder().encode(newValue)).flatMap { String(data: $0, encoding: .utf8) }
        }
    }

    static func currentStreak(in context: NSManagedObjectContext) -> Int {
        let calendar = Calendar.current
        var date = calendar.startOfDay(for: Date())
        var streak = 0

        // Check if today has an entry
        if fetchEntry(for: date, in: context) != nil {
            streak = 1
            date = calendar.date(byAdding: .day, value: -1, to: date)!
        }

        while fetchEntry(for: date, in: context) != nil {
            streak += 1
            date = calendar.date(byAdding: .day, value: -1, to: date)!
        }

        return streak
    }

    static func sevenDayAverage(in context: NSManagedObjectContext) -> Double? {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let weekAgo = calendar.date(byAdding: .day, value: -6, to: today) else { return nil }

        let entries = fetchEntries(from: weekAgo, to: calendar.date(byAdding: .day, value: 1, to: today)!, in: context)
        guard !entries.isEmpty else { return nil }

        let sum = entries.reduce(0.0) { $0 + Double($1.score) }
        return sum / Double(entries.count)
    }

    static func monthCompletion(for date: Date, in context: NSManagedObjectContext) -> Double {
        let calendar = Calendar.current
        let entries = fetchEntries(for: date, in: context)
        let today = calendar.startOfDay(for: Date())
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: date))!

        let isCurrentMonth = calendar.isDate(date, equalTo: today, toGranularity: .month)
        let daysElapsed: Int
        if isCurrentMonth {
            daysElapsed = calendar.dateComponents([.day], from: startOfMonth, to: today).day! + 1
        } else {
            daysElapsed = calendar.range(of: .day, in: .month, for: date)?.count ?? 30
        }

        guard daysElapsed > 0 else { return 0 }
        return Double(entries.count) / Double(daysElapsed)
    }
}
