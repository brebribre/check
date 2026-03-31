import SwiftUI
import CoreData

class CalendarViewModel: ObservableObject {
    @Published var currentMonth: Date = Date()
    @Published var entries: [Date: MoodEntry] = [:]
    @Published var selectedEntry: MoodEntry?
    @Published var selectedDate: Date?
    @Published var showEntryDetail = false
    @Published var showNewEntry = false

    private let calendar = Calendar.current

    var monthTitle: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: currentMonth)
    }

    var daysInMonth: [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: currentMonth),
              let firstDay = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth)) else {
            return []
        }

        // weekday: 1 = Sunday, 2 = Monday, ...
        // We want Monday-start, so Monday = 0 offset
        let weekday = calendar.component(.weekday, from: firstDay)
        let mondayOffset = (weekday + 5) % 7 // Convert to Monday-start (Monday = 0)

        var days: [Date?] = Array(repeating: nil, count: mondayOffset)

        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: firstDay) {
                days.append(date)
            }
        }

        return days
    }

    var weekdayHeaders: [String] {
        ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    }

    func loadEntries(context: NSManagedObjectContext) {
        let monthEntries = MoodEntry.fetchEntries(for: currentMonth, in: context)
        var dict: [Date: MoodEntry] = [:]
        for entry in monthEntries {
            if let date = entry.date {
                let normalized = calendar.startOfDay(for: date)
                dict[normalized] = entry
            }
        }
        entries = dict
    }

    func goToPreviousMonth() {
        if let newMonth = calendar.date(byAdding: .month, value: -1, to: currentMonth) {
            currentMonth = newMonth
        }
    }

    func goToNextMonth() {
        let today = Date()
        if let newMonth = calendar.date(byAdding: .month, value: 1, to: currentMonth),
           newMonth <= today {
            currentMonth = newMonth
        }
    }

    func isToday(_ date: Date) -> Bool {
        calendar.isDateInToday(date)
    }

    func isFuture(_ date: Date) -> Bool {
        date > calendar.startOfDay(for: Date())
    }

    func canGoNext() -> Bool {
        guard let nextMonth = calendar.date(byAdding: .month, value: 1, to: currentMonth) else { return false }
        return calendar.compare(nextMonth, to: Date(), toGranularity: .month) != .orderedDescending
    }

    func isMonthLocked(isPremium: Bool) -> Bool {
        guard !isPremium else { return false }
        let today = Date()
        let currentMonthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: today))!
        let previousMonthStart = calendar.date(byAdding: .month, value: -1, to: currentMonthStart)!
        let displayMonthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth))!

        return displayMonthStart < previousMonthStart
    }

    func selectEntry(for date: Date) {
        let normalized = calendar.startOfDay(for: date)
        if let entry = entries[normalized] {
            selectedEntry = entry
            showEntryDetail = true
        } else if !isFuture(date) {
            selectedDate = normalized
            showNewEntry = true
        }
    }
}
