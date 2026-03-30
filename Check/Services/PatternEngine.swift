import Foundation
import CoreData

struct PatternEngine {
    static func generateInsights(context: NSManagedObjectContext) -> [String] {
        let allEntries = MoodEntry.fetchAllEntries(in: context)
        guard allEntries.count >= 7 else { return [] }

        var insights: [String] = []
        let calendar = Calendar.current

        // Best day of week analysis
        var dayScores: [Int: [Double]] = [:]
        for entry in allEntries {
            guard let date = entry.date else { continue }
            let weekday = calendar.component(.weekday, from: date)
            dayScores[weekday, default: []].append(Double(entry.score))
        }

        let dayAverages = dayScores.mapValues { $0.reduce(0, +) / Double($0.count) }

        // Friday vs Monday comparison
        if let fridayAvg = dayAverages[6], let mondayAvg = dayAverages[2] {
            if fridayAvg - mondayAvg > 0.8 {
                insights.append("You tend to end the week stronger than you start it.")
            } else if mondayAvg - fridayAvg > 0.8 {
                insights.append("You tend to start the week with more energy than you end it.")
            }
        }

        // 30-day trend
        let today = calendar.startOfDay(for: Date())
        if let thirtyDaysAgo = calendar.date(byAdding: .day, value: -30, to: today),
           let sixtyDaysAgo = calendar.date(byAdding: .day, value: -60, to: today) {
            let recent = allEntries.filter { ($0.date ?? Date.distantPast) >= thirtyDaysAgo }
            let previous = allEntries.filter {
                let d = $0.date ?? Date.distantPast
                return d >= sixtyDaysAgo && d < thirtyDaysAgo
            }

            if !recent.isEmpty && !previous.isEmpty {
                let recentAvg = recent.map { Double($0.score) }.reduce(0, +) / Double(recent.count)
                let prevAvg = previous.map { Double($0.score) }.reduce(0, +) / Double(previous.count)

                if recentAvg > prevAvg + 0.3 {
                    insights.append("Your mood has been trending upward this month.")
                } else if prevAvg > recentAvg + 0.3 {
                    insights.append("Your mood has dipped a bit compared to last month.")
                }
            }
        }

        // Consistency check
        let scores = allEntries.map { Double($0.score) }
        let mean = scores.reduce(0, +) / Double(scores.count)
        let variance = scores.map { pow($0 - mean, 2) }.reduce(0, +) / Double(scores.count)
        let stddev = sqrt(variance)

        if stddev < 0.5 {
            insights.append("Your emotional baseline is very consistent.")
        } else if stddev > 1.3 {
            insights.append("Your mood has a wide range — you experience the full spectrum.")
        }

        // Best day
        if let bestDay = dayAverages.max(by: { $0.value < $1.value }) {
            let dayName = dayOfWeekName(bestDay.key)
            insights.append("\(dayName) tends to be your best day of the week.")
        }

        return insights
    }

    static func bestDayOfWeek(context: NSManagedObjectContext) -> [(weekday: Int, average: Double)] {
        let allEntries = MoodEntry.fetchAllEntries(in: context)
        let calendar = Calendar.current

        var dayScores: [Int: [Double]] = [:]
        for entry in allEntries {
            guard let date = entry.date else { continue }
            let weekday = calendar.component(.weekday, from: date)
            dayScores[weekday, default: []].append(Double(entry.score))
        }

        return (1...7).map { weekday in
            let avg = dayScores[weekday].map { $0.reduce(0, +) / Double($0.count) } ?? 0
            return (weekday: weekday, average: avg)
        }
    }

    static func monthlyAverages(context: NSManagedObjectContext) -> [(month: Date, average: Double)] {
        let allEntries = MoodEntry.fetchAllEntries(in: context)
        let calendar = Calendar.current

        var monthScores: [Date: [Double]] = [:]
        for entry in allEntries {
            guard let date = entry.date else { continue }
            let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: date))!
            monthScores[monthStart, default: []].append(Double(entry.score))
        }

        return monthScores.keys.sorted().map { month in
            let avg = monthScores[month]!.reduce(0, +) / Double(monthScores[month]!.count)
            return (month: month, average: avg)
        }
    }

    static func topWords(context: NSManagedObjectContext, limit: Int = 20) -> [(word: String, count: Int)] {
        let allEntries = MoodEntry.fetchAllEntries(in: context)
        let stopWords: Set<String> = ["the", "a", "an", "is", "was", "are", "were", "be", "been",
                                       "being", "have", "has", "had", "do", "does", "did", "will",
                                       "would", "could", "should", "may", "might", "shall", "can",
                                       "to", "of", "in", "for", "on", "with", "at", "by", "from",
                                       "as", "into", "through", "during", "before", "after", "and",
                                       "but", "or", "nor", "not", "so", "yet", "both", "either",
                                       "neither", "each", "every", "all", "any", "few", "more",
                                       "most", "other", "some", "such", "no", "only", "own", "same",
                                       "than", "too", "very", "just", "because", "about", "up",
                                       "out", "if", "then", "that", "this", "it", "its", "i", "my",
                                       "me", "we", "our", "you", "your", "he", "she", "they", "them",
                                       "his", "her", "what", "which", "who", "when", "where", "how",
                                       "really", "today", "day", "got", "went", "lot", "much", "also"]

        var wordCounts: [String: Int] = [:]
        for entry in allEntries {
            guard let note = entry.note else { continue }
            let words = note.lowercased()
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count > 2 && !stopWords.contains($0) }

            for word in words {
                wordCounts[word, default: 0] += 1
            }
        }

        return wordCounts
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map { (word: $0.key, count: $0.value) }
    }

    private static func dayOfWeekName(_ weekday: Int) -> String {
        let formatter = DateFormatter()
        return formatter.weekdaySymbols[weekday - 1]
    }
}
