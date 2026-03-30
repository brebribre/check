import SwiftUI
import CoreData

class InsightsViewModel: ObservableObject {
    @Published var weekdayAverages: [(weekday: Int, average: Double)] = []
    @Published var monthlyAverages: [(month: Date, average: Double)] = []
    @Published var insights: [String] = []
    @Published var topWords: [(word: String, count: Int)] = []

    func loadData(context: NSManagedObjectContext) {
        weekdayAverages = PatternEngine.bestDayOfWeek(context: context)
        monthlyAverages = PatternEngine.monthlyAverages(context: context)
        insights = PatternEngine.generateInsights(context: context)
        topWords = PatternEngine.topWords(context: context)
    }

    func weekdayName(_ weekday: Int) -> String {
        let formatter = DateFormatter()
        return formatter.shortWeekdaySymbols[weekday - 1]
    }

    func monthName(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"
        return formatter.string(from: date)
    }
}
