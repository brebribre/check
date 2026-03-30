import SwiftUI

// MARK: - Color Palette
extension Color {
    static let sage = Color(hex: "4A7C6F")
    static let sageFill = Color(hex: "EAF2EF")
    static let sageLight = Color(hex: "D0E8E2")
    static let appBackground = Color(hex: "FAFAF8")
    static let textPrimary = Color(hex: "1A2E2A")
    static let textSecondary = Color(hex: "4A5568")
    static let textTertiary = Color(hex: "718096")

    static let mood1 = Color(hex: "E57373")
    static let mood2 = Color(hex: "FFB74D")
    static let mood3 = Color(hex: "90A4AE")
    static let mood4 = Color(hex: "81C784")
    static let mood5 = Color(hex: "4A7C6F")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Mood Score Helpers
enum MoodScore: Int16, CaseIterable {
    case rough = 1
    case low = 2
    case okay = 3
    case good = 4
    case great = 5

    var emoji: String {
        switch self {
        case .rough: return "😔"
        case .low: return "😟"
        case .okay: return "😐"
        case .good: return "🙂"
        case .great: return "😊"
        }
    }

    var label: String {
        switch self {
        case .rough: return "Rough"
        case .low: return "Low"
        case .okay: return "Okay"
        case .good: return "Good"
        case .great: return "Great"
        }
    }

    var color: Color {
        switch self {
        case .rough: return .mood1
        case .low: return .mood2
        case .okay: return .mood3
        case .good: return .mood4
        case .great: return .mood5
        }
    }
}

// MARK: - Typography
extension Font {
    static let largeTitle = Font.custom("NewYork-Bold", size: 34, relativeTo: .largeTitle)
    static let appTitle1 = Font.custom("NewYork-Semibold", size: 28, relativeTo: .title)
    static let appTitle2 = Font.system(size: 22, weight: .semibold)
    static let appBody = Font.system(size: 17, weight: .regular)
    static let appCaption = Font.system(size: 13, weight: .regular)
}

// MARK: - Greeting
struct GreetingHelper {
    static func greeting(for date: Date = Date()) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5...11:
            return "Good morning — how are you feeling?"
        case 12...17:
            return "How's your day going?"
        case 18...23:
            return "How was today?"
        default:
            return "Still up — how are you feeling?"
        }
    }
}
